require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "should get index" do
    get users_path
    assert_response :success
    assert_includes response.body, "member"

    get new_user_path
    assert_response :success
    get edit_user_path(users(:member))
    assert_response :success
    get confirm_destroy_user_path(users(:member))
    assert_response :success
  end

  test "creates a user" do
    assert_difference -> { User.count }, 1 do
      post users_path, params: { user: { username: "new", password: "password123", password_confirmation: "password123", admin: "1" } }
    end
    assert_redirected_to users_path
    assert User.find_by(username: "new").admin?
  end

  test "create requires a password" do
    assert_no_difference -> { User.count } do
      post users_path, params: { user: { username: "new", password: "", password_confirmation: "" } }
    end
    assert_response :unprocessable_entity
  end

  test "update with a blank password keeps the current one" do
    patch user_path(users(:member)), params: { user: { username: "renamed", password: "", password_confirmation: "" } }
    assert_redirected_to users_path
    assert_equal "renamed", users(:member).reload.username
    assert users(:member).authenticate("password123")
  end

  test "update with a new password signs out the user" do
    session = users(:member).sessions.create!
    patch user_path(users(:member)), params: { user: { password: "newpassword123", password_confirmation: "newpassword123" } }
    assert users(:member).reload.authenticate("newpassword123")
    assert_not Session.exists?(session.id)
  end

  test "an admin cannot change their own role" do
    patch user_path(users(:admin)), params: { user: { admin: "0" } }
    assert users(:admin).reload.admin?
  end

  test "an admin cannot delete themselves" do
    assert_no_difference -> { User.count } do
      delete user_path(users(:admin))
    end
    assert_redirected_to users_path
  end

  test "deletes a user with their reads" do
    users(:member).message_reads.create!(message: Message.create!(app: App.system_app, level: "error", message: "boom"))
    assert_difference -> { User.count } => -1, -> { MessageRead.count } => -1 do
      delete user_path(users(:member))
    end
    assert_redirected_to users_path
  end

  test "a member cannot manage users" do
    sign_in_as users(:member)

    get users_path
    assert_redirected_to root_path
    get new_user_path
    assert_redirected_to root_path
    patch user_path(users(:member)), params: { user: { admin: "1" } }
    assert_redirected_to root_path
    delete user_path(users(:admin))
    assert_redirected_to root_path

    assert_not users(:member).reload.admin?
    assert User.exists?(users(:admin).id)
  end

  test "the users link is shown to admins only" do
    get root_path
    assert_select "a[href=?]", users_path

    sign_in_as users(:member)
    get root_path
    assert_select "a[href=?]", users_path, count: 0
  end
end
