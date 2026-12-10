require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:admin)
  end

  test "redirects to login when not authenticated" do
    get root_path
    assert_redirected_to new_session_path
  end

  test "login with valid credentials" do
    post session_path, params: { username: "admin", password: "password123" }
    assert_redirected_to root_url
    follow_redirect!
    assert_response :success
  end

  test "login with invalid credentials" do
    post session_path, params: { username: "admin", password: "wrong" }
    assert_redirected_to new_session_path
    get root_path
    assert_redirected_to new_session_path
  end

  test "logout" do
    sign_in_as @user
    assert_difference -> { Session.count }, -1 do
      delete session_path
    end
    assert_redirected_to new_session_path
    get root_path
    assert_redirected_to new_session_path
  end

  test "external API does not require login" do
    put "/api/v1/message", params: { level: "error", message: "x" }
    assert_not_equal new_session_path, URI(response.location.to_s).path if response.redirect?
    assert_not_equal 302, response.status
  end

  test "the return URL after login is always a local path" do
    get root_path
    assert_redirected_to new_session_path
    assert_equal root_path, session[:return_to_after_authenticating]
  end

  test "registration is closed when a user exists" do
    get new_registration_path
    assert_redirected_to root_path
    assert_no_difference -> { User.count } do
      post registration_path, params: { user: { username: "x", password: "password123", password_confirmation: "password123" } }
    end
  end

  test "first user can register and is logged in" do
    User.destroy_all
    get new_session_path
    assert_redirected_to new_registration_path

    assert_difference -> { User.count }, 1 do
      post registration_path, params: { user: { username: "first", password: "password123", password_confirmation: "password123" } }
    end
    assert_redirected_to root_path
    follow_redirect!
    assert_response :success
  end

  test "change password requires current password" do
    sign_in_as @user
    patch password_settings_path, params: { user: { current_password: "wrong", password: "newpassword1", password_confirmation: "newpassword1" } }
    assert_response :unprocessable_entity
    assert @user.reload.authenticate("password123")

    patch password_settings_path, params: { user: { current_password: "password123", password: "newpassword1", password_confirmation: "newpassword1" } }
    assert_redirected_to settings_path
    assert @user.reload.authenticate("newpassword1")
  end

  test "changing the password revokes other sessions" do
    sign_in_as @user
    other_session = @user.sessions.create!(user_agent: "Other browser", ip_address: "127.0.0.2")

    patch password_settings_path, params: { user: { current_password: "password123", password: "newpassword1", password_confirmation: "newpassword1" } }

    assert_redirected_to settings_path
    assert_nil Session.find_by(id: other_session.id)
  end
end
