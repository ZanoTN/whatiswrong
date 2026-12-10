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

  test "send test delivers a sample message even when inactive, without logging it" do
    notification = Notification.create!(name: "Telegram team", service: "telegram", chat_id: "1", bot_token: "token", active: false)

    assert_no_difference [ "NotificationDelivery.count", "Message.count", "App.count" ] do
      post send_test_notification_path(notification)
    end

    assert_redirected_to notifications_path
    assert_equal I18n.t("custom.notification.message.test_sent", notification_title: "Telegram team"), flash[:notice]
  end

  test "edit hides the stored secrets and update keeps them when left blank" do
    notification = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://example.test/hook")

    get edit_notification_path(notification)
    assert_response :success
    assert_not_includes response.body, "https://example.test/hook"

    patch notification_path(notification), params: { notification: { name: "Discord renamed", webhook_url: "" } }

    assert_redirected_to notifications_path
    assert_equal [ "Discord renamed", "https://example.test/hook" ], notification.reload.then { [ it.name, it.webhook_url ] }
  end

  test "send test shows why the message was not sent" do
    notification = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://example.test/hook")
    default_host = Rails.application.config.default_host
    Rails.application.config.default_host = nil
    begin
      post send_test_notification_path(notification)
    ensure
      Rails.application.config.default_host = default_host
    end

    assert_redirected_to notifications_path
    assert_includes flash[:alert], "APP_HOST is not configured"
  end

  test "demo version does not send notifications" do
    notification = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://example.test/hook")
    ENV["DEMO_VERSION"] = "true"
    begin
      post send_test_notification_path(notification)
    ensure
      ENV.delete("DEMO_VERSION")
    end

    assert_includes flash[:alert], I18n.t("custom.demo.notifications_disabled")
  end

  test "email test message is sent through the notification SMTP settings" do
    notification = Notification.create!(name: "Mail", service: "email", smtp_host: "smtp.example.test", smtp_port: "587",
                                        email_from: "wiw@example.test", email_to: "team@example.test")

    assert_emails 1 do
      post send_test_notification_path(notification)
    end
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ "team@example.test" ], mail.to
    assert_includes mail.body.encoded, "http://example.com/"
  end

  test "index has a send test button for each notification" do
    notification = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://example.test/hook")

    get notifications_path

    assert_select "form[action=?][data-turbo-frame=_top] button", send_test_notification_path(notification)
  end
end
