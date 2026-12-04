require "test_helper"

class SettingsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "should get index" do
    get settings_path
    assert_response :success
  end

  test "index works when no settings record exists" do
    Setting.delete_all
    get settings_path
    assert_response :success
    assert_equal 1, Setting.count
  end

  test "should update preferences" do
    patch settings_path, params: { setting: { language: "it", default_theme: "light" } }
    assert_redirected_to settings_path
    assert_equal "it", Setting.current.language
    assert_equal "light", Setting.current.default_theme
  end

  test "change password rejects a blank new password" do
    patch password_settings_path, params: { user: { current_password: "password123", password: "", password_confirmation: "" } }
    assert_response :unprocessable_entity
    assert users(:admin).reload.authenticate("password123")
  end
end
