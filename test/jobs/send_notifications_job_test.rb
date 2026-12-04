require "test_helper"

class SendNotificationsJobTest < ActiveJob::TestCase
  test "sends through active notifications for every app and the linked ones" do
    app = App.create!(name: "Billing")
    linked = Notification.create!(name: "Linked", service: "discord", webhook_url: "https://example.test/hook")
    Notification.create!(name: "Global", service: "discord", webhook_url: "https://example.test/hook", all_apps: true)
    Notification.create!(name: "Unlinked", service: "discord", webhook_url: "https://example.test/hook")
    Notification.create!(name: "Inactive", service: "discord", webhook_url: "https://example.test/hook", all_apps: true, active: false)
    app.notifications << linked
    message = Message.create!(app: app, level: "error", message: "boom")

    sent = []
    service = NotificationsService::Discord
    original = service.method(:send_message)
    service.define_singleton_method(:send_message) { |notification, *| sent << notification.name }
    SendNotificationsJob.perform_now(message.id)

    assert_equal %w[ Global Linked ], sent.sort
  ensure
    service.define_singleton_method(:send_message, original)
  end

  test "the same error repeated within the window is notified once, then summarized" do
    app = App.create!(name: "Billing")
    Notification.create!(name: "Global", service: "discord", webhook_url: "https://example.test/hook", all_apps: true)
    sent = spy_discord

    first = Message.create!(app: app, level: "error", message: "boom")
    assert_enqueued_with(job: SendRepeatedNotificationsJob, at: first.created_at + Message::NOTIFICATION_WINDOW) do
      SendNotificationsJob.perform_now(first.id)
    end

    repeats = travel(5.minutes) { 3.times.map { Message.create!(app: app, level: "error", message: "boom") } }
    other = travel(5.minutes) { Message.create!(app: app, level: "error", message: "other") }
    repeats.each { |repeat| SendNotificationsJob.perform_now(repeat.id) }
    SendNotificationsJob.perform_now(other.id)

    assert_equal [ [ first.id, 0 ], [ other.id, 0 ] ], sent

    travel(Message::NOTIFICATION_WINDOW) { SendRepeatedNotificationsJob.perform_now(first.fingerprint, first.created_at) }

    assert_equal [ repeats.last.id, 3 ], sent.last
  ensure
    restore_discord
  end

  test "no summary without repetitions, and a new window after the end of the previous one" do
    app = App.create!(name: "Billing")
    Notification.create!(name: "Global", service: "discord", webhook_url: "https://example.test/hook", all_apps: true)
    sent = spy_discord

    first = Message.create!(app: app, level: "error", message: "boom")
    SendNotificationsJob.perform_now(first.id)
    SendRepeatedNotificationsJob.perform_now(first.fingerprint, first.created_at)
    assert_equal [ [ first.id, 0 ] ], sent

    later = travel(Message::NOTIFICATION_WINDOW + 1.second) { Message.create!(app: app, level: "error", message: "boom") }
    SendNotificationsJob.perform_now(later.id)
    assert_equal [ later.id, 0 ], sent.last
  ensure
    restore_discord
  end

  private

  def spy_discord
    sent = []
    @original = NotificationsService::Discord.method(:send_message)
    NotificationsService::Discord.define_singleton_method(:send_message) do |_notification, message, repeat_count: 0|
      sent << [ message.id, repeat_count ]
    end
    sent
  end

  def restore_discord
    NotificationsService::Discord.define_singleton_method(:send_message, @original) if @original
  end
end
