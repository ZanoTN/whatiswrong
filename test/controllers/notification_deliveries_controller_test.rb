require "test_helper"

class NotificationDeliveriesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "index lists the deliveries, filters by status and is linked from the notifications page" do
    notification = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://example.test/hook", all_apps: true)
    ok = Message.create!(app: App.system_app, level: "error", message: "delivered boom")
    ko = Message.create!(app: App.system_app, level: "error", message: "failed boom")
    notification.deliveries.create!(message: ok, notification_name: "Discord", service: "discord", status: :sent)
    notification.deliveries.create!(message: ko, notification_name: "Discord", service: "discord", status: :failed, error: "timeout")

    get notifications_path
    assert_select "a[href=?]", notification_deliveries_path

    get notification_deliveries_path(q: { status_eq: "failed" })

    assert_response :success
    assert_select "aside.sidebar a[href=?][aria-current=page]", notifications_path
    assert_select "turbo-frame#deliveries_list td", text: /failed boom/
    assert_select "turbo-frame#deliveries_list td", text: /timeout/
    assert_select "turbo-frame#deliveries_list td", text: /delivered boom/, count: 0
  end
end
