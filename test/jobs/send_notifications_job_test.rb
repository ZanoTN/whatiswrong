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
    service.define_singleton_method(:send_message) { |notification, _| sent << notification.name }
    SendNotificationsJob.perform_now(message.id)

    assert_equal %w[ Global Linked ], sent.sort
  ensure
    service.define_singleton_method(:send_message, original)
  end
end
