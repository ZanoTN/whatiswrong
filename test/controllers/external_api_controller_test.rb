require "test_helper"

class ExternalApiControllerTest < ActionDispatch::IntegrationTest
  setup { @external_app = App.create!(name: "External app") }

  test "creates a message with a valid API key" do
    assert_difference -> { Message.count }, 1 do
      put "/api/v1/message", params: { key: @external_app.api_key, level: "error", message: "boom" }, as: :json
    end

    assert_response :created
    assert_equal @external_app, Message.last.app
  end

  test "rejects missing, invalid and non-string API keys" do
    put "/api/v1/message", params: { level: "error", message: "boom" }, as: :json
    assert_response :unauthorized

    put "/api/v1/message", params: { key: "wrong", level: "error", message: "boom" }, as: :json
    assert_response :unauthorized

    assert_no_difference -> { Message.count } do
      put "/api/v1/message", params: { key: [ @external_app.api_key ], level: "error", message: "boom" }, as: :json
    end
    assert_response :unauthorized
  end

  test "rejects invalid level and out-of-range occurred_at" do
    put "/api/v1/message", params: { key: @external_app.api_key, level: "bogus", message: "boom" }, as: :json
    assert_response :bad_request

    assert_no_difference -> { Message.count } do
      put "/api/v1/message", params: { key: @external_app.api_key, level: "error", message: "boom", occurred_at: "2099-01-01T00:00:00Z" }, as: :json
    end
    assert_response :bad_request
  end
end
