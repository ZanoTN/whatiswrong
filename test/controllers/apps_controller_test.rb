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
    Message.create!(app: app, level: "error", message: "boom again", readed_at: Time.current)

    get apps_path(q: { name_i_cont: "BILL" })

    assert_response :success
    assert_includes response.body, "Billing"
    assert_includes response.body, 'href="/messages?q%%5Bapp_id_eq%%5D=%d&amp;q%%5Blevel_eq%%5D=error">2</a>' % app.id
    assert_includes response.body, 'href="/messages?q%%5Bapp_id_eq%%5D=%d&amp;q%%5Breaded_at_null%%5D=1">1</a>' % app.id
  end

  test "index ignores a malformed q parameter" do
    get apps_path(q: "not-a-hash")
    assert_response :success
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

  test "should get new" do
    get new_app_path
    assert_response :success
  end

  test "the system app cannot be modified, deleted or have its key regenerated" do
    system_app = App.system_app
    original_key = system_app.api_key

    patch app_path(system_app), params: { app: { name: "Renamed" } }
    assert_redirected_to apps_path
    assert_equal App::SYSTEM_APP_NAME, system_app.reload.name

    assert_no_difference -> { App.count } do
      delete app_path(system_app)
    end
    assert_redirected_to apps_path

    put regenerate_api_key_app_path(system_app)
    assert_redirected_to apps_path
    assert_equal original_key, system_app.reload.api_key
  end
end
