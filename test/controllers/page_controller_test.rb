require "test_helper"

class PageControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:admin) }

  test "should get index" do
    get root_path
    assert_response :success
  end

  test "index groups recent messages by day, level and app" do
    app = App.create!(name: "Dashboard app")
    Message.create!(app: app, level: "error", message: "boom", occurred_at: Time.current)
    Message.create!(app: app, level: "error", message: "boom", occurred_at: Time.current)
    Message.create!(app: app, level: "info", message: "hi", occurred_at: 1.day.ago)
    Message.create!(app: app, level: "error", message: "old", occurred_at: 40.days.ago)

    get root_path(period: "30d")
    assert_response :success

    daily = controller.instance_variable_get(:@graph_data)
    assert_equal 30, daily[:labels].size
    assert_equal Date.current.iso8601, daily[:labels].last
    assert_equal 2, daily[:series]["error"].last
    assert_equal 1, daily[:series]["info"][-2]
    assert_equal 2, daily[:series]["error"].sum

    apps = controller.instance_variable_get(:@top_apps)
    assert_equal [ app.id ], apps.map { |a| a[:app_id] }
    assert_equal({ "error" => 2, "warning" => 0, "info" => 1 }, apps.first[:counts])

    top = controller.instance_variable_get(:@top_errors)
    assert_equal [ [ "boom", 2 ] ], top.map { |e| [ e[:message], e[:count] ] }

    stats = controller.instance_variable_get(:@stats)
    assert_equal 2, stats[:errors]
    assert_equal 1, stats[:active_apps]
  end

  test "index with 24h period groups by hour and compares with the previous period" do
    app = App.create!(name: "Hourly app")
    Message.create!(app: app, level: "error", message: "now", occurred_at: Time.current)
    Message.create!(app: app, level: "error", message: "yesterday", occurred_at: 30.hours.ago)
    Message.create!(app: app, level: "error", message: "yesterday", occurred_at: 30.hours.ago)

    get root_path(period: "24h")
    assert_response :success

    hourly = controller.instance_variable_get(:@graph_data)
    assert_equal :hour, hourly[:bucket]
    assert_equal 24, hourly[:labels].size
    assert_equal 1, hourly[:series]["error"].last

    stats = controller.instance_variable_get(:@stats)
    assert_equal 1, stats[:errors]
    assert_equal 2, stats[:previous_errors]
    assert_includes response.body, "-50%"
  end

  test "should get api docs" do
    get api_docs_path
    assert_response :success
    assert_includes response.body, "YOUR_API_KEY"
    assert_not_includes response.body, "translation missing"
  end

  test "api docs examples use the given key" do
    get api_docs_path(key: "abc123")
    assert_response :success
    assert_includes response.body, "abc123"
    assert_not_includes response.body, "YOUR_API_KEY"
  end

  test "api docs show a prompt for AI assistants with endpoint and key" do
    get api_docs_path(key: "abc123")
    assert_response :success
    assert_select "#ai-assistant pre", text: /PUT http:\/\/www\.example\.com\/api\/v1\/message.*"abc123"/m
    assert_select "#ai-assistant pre", text: %r{http://www\.example\.com/docs/api\.md}
    assert_select "a[href=?]", api_docs_markdown_path
  end
end
