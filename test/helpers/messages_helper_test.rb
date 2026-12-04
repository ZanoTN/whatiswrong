require "test_helper"

class MessagesHelperTest < ActionView::TestCase
  include CodeHelper

  test "filters sensitive keys of the context, nested and in arrays" do
    html = highlight_context({ user_id: 1, password: "hunter2", headers: { api_key: "abc" }, items: [ { token: "t" } ] }.to_json)

    assert_includes html, ">1<"
    assert_includes html, "[FILTERED]"
    assert_not_includes html, "hunter2"
    assert_not_includes html, "abc"
    assert_not_includes html, %("t")
  end

  test "shows a non-JSON context as it is" do
    assert_equal "user 42", highlight_context("user 42")
    assert_equal "", highlight_context(nil)
  end
end
