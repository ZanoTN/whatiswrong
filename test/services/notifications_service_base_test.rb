require "test_helper"

class NotificationsServiceBaseTest < ActiveSupport::TestCase
  setup do
    @message = Message.create!(app: App.system_app, level: "error", message: "boom")
    @original_host = Rails.application.config.default_host
  end

  teardown { Rails.application.config.default_host = @original_host }

  test "builds the message link from APP_HOST" do
    {
      "example.com" => "http://example.com/messages/#{@message.id}",
      "192.168.1.10:8085" => "http://192.168.1.10:8085/messages/#{@message.id}",
      "https://errors.example.com" => "https://errors.example.com/messages/#{@message.id}",
      "https://errors.example.com:8443/" => "https://errors.example.com:8443/messages/#{@message.id}",
      "https://example.com/whatiswrong" => "https://example.com/whatiswrong/messages/#{@message.id}"
    }.each do |host, url|
      Rails.application.config.default_host = host
      assert_equal url, NotificationsService::Base.get_message_url(@message), host
    end
  end

  test "raises a clear error when APP_HOST is missing" do
    Rails.application.config.default_host = nil
    error = assert_raises(RuntimeError) { NotificationsService::Base.get_message_url(@message) }
    assert_match "APP_HOST", error.message
  end
end
