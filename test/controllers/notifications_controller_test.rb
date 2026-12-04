require "test_helper"

class NotificationsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "index lists notifications, searches by name and is linked from the sidebar" do
    Notification.create!(name: "Discord alerts", service: "discord", webhook_url: "https://example.test/hook", all_apps: true)
    Notification.create!(name: "Telegram team", service: "telegram", chat_id: "1", bot_token: "token")

    get notifications_path(q: { name_i_cont: "DISCORD" })

    assert_response :success
    assert_select "aside.sidebar a[href=?][aria-current=page]", notifications_path
    assert_select "turbo-frame#notifications_list td", text: /Discord alerts/
    assert_select "turbo-frame#notifications_list td", text: /Telegram team/, count: 0
  end

  test "should get new" do
    get new_notification_path
    assert_response :success
  end

  test "create saves levels and the all apps flag" do
    post notifications_path, params: { notification: {
      name: "Discord", service: "discord", webhook_url: "https://example.test/hook",
      level_error: "1", level_warning: "1", level_info: "0", all_apps: "1"
    } }

    assert_redirected_to notifications_path
    notification = Notification.find_by!(name: "Discord")
    assert notification.level_error
    assert notification.level_warning
    assert_not notification.level_info
    assert notification.all_apps
  end

  test "create without levels is rejected" do
    post notifications_path, params: { notification: {
      name: "Discord", service: "discord", webhook_url: "https://example.test/hook",
      level_error: "0", level_warning: "0", level_info: "0"
    } }

    assert_response :unprocessable_entity
  end
end
