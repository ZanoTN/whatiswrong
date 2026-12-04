require "test_helper"

class NotificationsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "should get new" do
    get new_notification_path
    assert_response :success
  end
end
