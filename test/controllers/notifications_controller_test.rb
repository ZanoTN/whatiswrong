require "test_helper"

class NotificationsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "should get new" do
    get new_notification_path
    assert_response :success
  end

  test "notifications cannot be updated through a GET request" do
    notification = Notification.create!(name: "Discord test", service: "discord",
      webhook_url: "https://discord.com/api/webhooks/123/abc")

    get "/notifications/update", params: { id: notification.id, notification: { active: false } }

    assert_response :not_found
    assert notification.reload.active
  end

  test "notifications are updated through PATCH" do
    notification = Notification.create!(name: "Discord test", service: "discord",
      webhook_url: "https://discord.com/api/webhooks/123/abc")

    patch notification_path(notification), params: { notification: { active: false } }
    assert_redirected_to settings_path
    assert_not notification.reload.active
  end
end
