require "test_helper"

class AppsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "should get index" do
    get apps_path
    assert_response :success
  end

  test "index shows message counts and searches case-insensitively" do
    app = App.create!(name: "Billing")
    Message.create!(app: app, level: "error", message: "boom")
    users(:admin).message_reads.create!(message: Message.create!(app: app, level: "error", message: "boom again"))

    get apps_path(q: { name_i_cont: "BILL" })

    assert_response :success
    assert_includes response.body, "Billing"
    assert_includes response.body, 'href="/messages?q%%5Bapp_id_eq%%5D=%d&amp;q%%5Blevel_eq%%5D=error">2</a>' % app.id
    assert_includes response.body, 'href="/messages?q%%5Bapp_id_eq%%5D=%d&amp;q%%5Bunread%%5D=1">1</a>' % app.id
  end

  test "edit links in the list leave the turbo frame" do
    app = App.create!(name: "Editable")
    get apps_path
    assert_select "turbo-frame#apps_list a[href=?][data-turbo-frame=_top]", edit_app_path(app)
  end

  test "edit is a full page" do
    app = App.create!(name: "Editable")
    get edit_app_path(app)
    assert_response :success
    assert_select "main form[action=?]", app_path(app)
    assert_select "turbo-frame#modal .modal", count: 0
  end

  test "update redirects back to the edit page; invalid update re-renders it" do
    app = App.create!(name: "Editable")

    patch app_path(app), params: { app: { name: "Renamed" } }
    assert_redirected_to edit_app_path(app)
    assert_equal "Renamed", app.reload.name

    patch app_path(app), params: { app: { name: "" } }
    assert_response :unprocessable_entity
    assert_select "main form[action=?]", app_path(app)
  end

  test "update links and unlinks notifications, keeping links of notifications sent for every app" do
    app = App.create!(name: "Editable")
    discord = Notification.create!(name: "Discord", service: "discord", webhook_url: "https://example.test/hook")
    global = Notification.create!(name: "Global", service: "discord", webhook_url: "https://example.test/hook", all_apps: true)
    app.notifications << global

    get edit_app_path(app)
    assert_select "input[type=checkbox][name='app[notification_ids][]'][value=?]", discord.id.to_s
    assert_select "input[type=checkbox][disabled][checked]"

    patch app_path(app), params: { app: { notification_ids: [ "", discord.id, global.id ] } }
    assert_redirected_to edit_app_path(app)
    assert_equal [ discord, global ].map(&:id).sort, app.reload.notification_ids.sort

    patch app_path(app), params: { app: { notification_ids: [ "" ] } }
    assert_empty app.reload.notifications
  end

  test "should get new" do
    get new_app_path
    assert_response :success
  end
end
