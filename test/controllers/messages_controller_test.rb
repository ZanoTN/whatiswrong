require "test_helper"

class MessagesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "should get index" do
    get messages_path
    assert_response :success
  end

  test "index filters by level and unread" do
    read = Message.create!(app: App.system_app, level: "error", message: "already seen")
    users(:admin).message_reads.create!(message: read)
    unread = Message.create!(app: App.system_app, level: "error", message: "unread error")
    users(:member).message_reads.create!(message: unread)
    info = Message.create!(app: App.system_app, level: "info", message: "unread info")

    get messages_path(q: { level_eq: "error", unread: "1" })

    assert_response :success
    assert_includes response.body, unread.message
    assert_not_includes response.body, read.message
    assert_not_includes response.body, info.message
  end

  test "index filters by date range including the whole end day" do
    inside = Message.create!(app: App.system_app, level: "error", message: "inside range", occurred_at: Time.zone.parse("2026-03-10 23:30"))
    before = Message.create!(app: App.system_app, level: "error", message: "before range", occurred_at: Time.zone.parse("2026-03-08 12:00"))
    after = Message.create!(app: App.system_app, level: "error", message: "after range", occurred_at: Time.zone.parse("2026-03-11 00:30"))

    get messages_path(q: { occurred_at_gteq: "2026-03-09", occurred_at_lteq_end_of_day: "2026-03-10" })

    assert_response :success
    assert_includes response.body, inside.message
    assert_not_includes response.body, before.message
    assert_not_includes response.body, after.message
  end

  test "index searches the message case-insensitively, not the encrypted backtrace" do
    by_text = Message.create!(app: App.system_app, level: "error", message: "NeedleInText")
    by_backtrace = Message.create!(app: App.system_app, level: "error", message: "in backtrace", backtrace: "needle.rb:1")
    other = Message.create!(app: App.system_app, level: "error", message: "unrelated")

    get messages_path(q: { message_i_cont: "needle" })

    assert_includes response.body, by_text.message
    assert_not_includes response.body, by_backtrace.message
    assert_not_includes response.body, other.message
  end

  test "index sorts by the requested column and ignores unknown filters" do
    Message.create!(app: App.system_app, level: "error", message: "aaa first")
    Message.create!(app: App.system_app, level: "error", message: "zzz last")

    get messages_path(q: { s: "message desc", api_key_eq: "x" })

    assert_response :success
    assert_operator response.body.index("zzz last"), :<, response.body.index("aaa first")
  end

  test "index keeps the filter values in the form" do
    get messages_path(q: { level_eq: "error", unread: "1", app_id_eq: App.system_app.id,
                           occurred_at_gteq: "2026-03-09", occurred_at_lteq_end_of_day: "2026-03-10",
                           message_i_cont: "boom" })

    assert_select "input[name='q[level_eq]'][value=error][checked]"
    assert_select "input[name='q[unread]'][checked]"
    assert_select "select[name='q[app_id_eq]'] option[selected][value=?]", App.system_app.id.to_s
    assert_select "input[name='q[occurred_at_gteq]'][value='2026-03-09']"
    assert_select "input[name='q[occurred_at_lteq_end_of_day]'][value='2026-03-10']"
    assert_select "input[name='q[message_i_cont]'][value=boom]"
  end

  test "mark_as_read only marks messages matching the filters" do
    error = Message.create!(app: App.system_app, level: "error", message: "e")
    info = Message.create!(app: App.system_app, level: "info", message: "i")

    patch mark_as_read_messages_path, params: { q: { level_eq: "error" } }

    assert_redirected_to messages_path(q: { level_eq: "error" })
    assert_equal [ error ], users(:admin).message_reads.map(&:message)
    assert_empty users(:member).message_reads
    assert_includes Message.unread_by(users(:admin)), info
  end

  test "show marks the message as read only for the current user" do
    message = Message.create!(app: App.system_app, level: "error", message: "boom")

    get message_path(message)
    get message_path(message)

    assert_not_includes Message.unread_by(users(:admin)), message
    assert_includes Message.unread_by(users(:member)), message
  end

  test "show redirects when the message does not exist" do
    get message_path(id: 0)
    assert_redirected_to messages_path
  end

  test "show handles empty and plain-text context and backtrace" do
    empty = Message.create!(app: App.system_app, level: "info", message: "no extras")
    get message_path(empty)
    assert_response :success

    plain = Message.create!(app: App.system_app, level: "error", message: "plain", context: "user 42", backtrace: [ "a.rb:1", "b.rb:2" ])
    get message_path(plain)
    assert_response :success
    assert_includes response.body, "user 42"
    assert_equal "a.rb:1\nb.rb:2", css_select("pre.code code").first.text
  end

  test "show links back to the filtered list it came from" do
    message = Message.create!(app: App.system_app, level: "error", message: "boom")
    get message_path(message), headers: { "Referer" => "http://www.example.com/messages?q%5Blevel_eq%5D=error" }
    assert_includes response.body, 'href="/messages?q%5Blevel_eq%5D=error"'
  end

  test "mark_as_unread removes only the current user's read" do
    message = Message.create!(app: App.system_app, level: "error", message: "boom")
    users(:admin).message_reads.create!(message: message)
    users(:member).message_reads.create!(message: message)

    patch mark_as_unread_message_path(message)

    assert_redirected_to messages_path
    assert_includes Message.unread_by(users(:admin)), message
    assert_not_includes Message.unread_by(users(:member)), message
  end

  test "show escapes HTML in message context" do
    message = Message.create!(
      app: App.system_app,
      level: "error",
      message: "boom",
      occurred_at: Time.current,
      context: { user_agent: "<script>alert(1)</script>" }.to_json
    )

    get message_path(message)

    assert_response :success
    assert_not_includes response.body, "<script>alert(1)</script>"
    assert_includes response.body, "&lt;script&gt;alert(1)&lt;/script&gt;"
  end

  test "show hides the sensitive keys of the context" do
    message = Message.create!(app: App.system_app, level: "error", message: "boom",
                              context: { user_id: 7, password: "hunter2" }.to_json)

    get message_path(message)

    assert_not_includes response.body, "hunter2"
    assert_includes response.body, "[FILTERED]"
  end
end
