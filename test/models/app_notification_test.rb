require "test_helper"

# == Schema Information
#
# Table name: app_notifications
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  app_id          :bigint           not null
#  notification_id :bigint           not null
#
# Indexes
#
#  index_app_notifications_on_app_id                      (app_id)
#  index_app_notifications_on_app_id_and_notification_id  (app_id,notification_id) UNIQUE
#  index_app_notifications_on_notification_id             (notification_id)
#
# Foreign Keys
#
#  fk_rails_...  (app_id => apps.id)
#  fk_rails_...  (notification_id => notifications.id)
#
class AppNotificationTest < ActiveSupport::TestCase
  test "an app links to a notification only once" do
    app = App.create!(name: "Billing")
    notification = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://example.test/hook")
    AppNotification.create!(app: app, notification: notification)

    assert_not AppNotification.new(app: app, notification: notification).valid?
  end
end
