require "test_helper"

# == Schema Information
#
# Table name: notification_deliveries
#
#  id                :bigint           not null, primary key
#  error             :text
#  notification_name :string           not null
#  repeat_count      :integer          default(0), not null
#  service           :string           not null
#  status            :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  message_id        :bigint
#  notification_id   :bigint
#
# Indexes
#
#  index_notification_deliveries_on_created_at       (created_at)
#  index_notification_deliveries_on_message_id       (message_id)
#  index_notification_deliveries_on_notification_id  (notification_id)
#
# Foreign Keys
#
#  fk_rails_...  (message_id => messages.id) ON DELETE => nullify
#  fk_rails_...  (notification_id => notifications.id) ON DELETE => nullify
#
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
