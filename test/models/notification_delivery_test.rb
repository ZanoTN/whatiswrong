require "test_helper"

class NotificationDeliveryTest < ActiveSupport::TestCase
  setup do
    @notification = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://discord.test/hook/secret")
    @message = Message.create!(app: App.system_app, level: "error", message: "boom")
  end

  test "a successful send is recorded as sent" do
    @notification.send_message(@message, repeat_count: 3)

    delivery = @notification.deliveries.last
    assert delivery.sent?
    assert_equal @message, delivery.message
    assert_equal "Discord", delivery.notification_name
    assert_equal "discord", delivery.service
    assert_equal 3, delivery.repeat_count
    assert_nil delivery.error
  end

  test "a failed send is recorded with the error, without the credentials" do
    original = NotificationsService::Discord.method(:send_message)
    NotificationsService::Discord.define_singleton_method(:send_message) { |*, **| raise "POST https://discord.test/hook/secret: 404" }

    assert_raises(RuntimeError) { @notification.send_message(@message) }

    delivery = @notification.deliveries.last
    assert delivery.failed?
    assert_equal "POST [FILTERED]: 404", delivery.error
  ensure
    NotificationsService::Discord.define_singleton_method(:send_message, original)
  end

  test "skipped sends are not recorded" do
    @notification.update!(level_error: false, level_warning: true)
    @notification.send_message(@message)

    assert_equal 0, @notification.deliveries.count
  end

  test "deliveries are kept when the notification and the message are deleted" do
    @notification.send_message(@message)
    @notification.destroy
    @message.destroy

    delivery = NotificationDelivery.last
    assert_nil delivery.notification_id
    assert_nil delivery.message_id
    assert_equal "Discord", delivery.notification_name
  end

  test "delete_expired removes the deliveries older than the retention" do
    @notification.send_message(@message)
    travel(NotificationDelivery::RETENTION + 1.day) { @notification.send_message(@message) }

    travel(NotificationDelivery::RETENTION + 1.day) { NotificationDelivery.delete_expired }
    assert_equal 1, NotificationDelivery.count
  end
end
