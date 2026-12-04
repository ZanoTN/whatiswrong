require "test_helper"

class ApiDocsMarkdownTest < ActionDispatch::IntegrationTest
  test "markdown docs are public and served as text/markdown" do
    get api_docs_markdown_path, headers: { "User-Agent" => "curl/8.5.0" }
    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_includes response.body, "PUT http://www.example.com/api/v1/message"
    assert_includes response.body, "### Python (FastAPI)"
    assert_includes response.body, '"key": "YOUR_API_KEY"'
    assert_not_includes response.body, "&quot;"
    assert_not_includes response.body, "<span"
  end

  test "markdown docs never contain an api key" do
    get api_docs_markdown_path(key: "abc123")
    assert_response :success
    assert_not_includes response.body, "abc123"
  end

  test "html docs still require login" do
    get api_docs_path
    assert_redirected_to new_session_path
  end
end
