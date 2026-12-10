require "test_helper"

class NotificationsServiceSlackWebhookTest < ActiveSupport::TestCase
  setup do
    @host = Rails.application.config.default_host
    Rails.application.config.default_host = "https://errors.test"
    @message = Message.new(app: App.new(name: "Shop"), level: "error", message: "Boom <b> & co",
                           context: { password: "hunter2" }.to_json, occurred_at: Time.current)
  end

  teardown { Rails.application.config.default_host = @host }

  test "slack escapes the text and filters the context" do
    payload = NotificationsService::Slack.payload(@message, repeat_count: 2)

    assert_equal "SHOP - Boom &lt;b&gt; &amp; co", payload[:text]
    assert_includes payload.to_json, "[FILTERED]"
    assert_not_includes payload.to_json, "hunter2"
  end

  test "slack keeps long texts within the limit" do
    @message.backtrace = "<" * 10_000

    NotificationsService::Slack.payload(@message)[:blocks].each do |block|
      assert_operator block[:text][:text].length, :<=, 3000
    end
  end

  test "webhook sends the message fields with the filtered context" do
    payload = NotificationsService::Webhook.payload(@message)

    assert_equal [ "Shop", "error", "Boom <b> & co" ], payload.values_at(:app, :level, :message)
    assert_not_includes payload[:context], "hunter2"
  end

  test "slack and webhook require the URL and can be tested" do
    %w[ slack webhook ].each do |service|
      notification = Notification.new(name: "Hook", service: service)
      assert_not notification.valid?
      assert notification.errors.added?(:webhook_url, :blank)

      notification.webhook_url = "https://example.test/hook"
      assert notification.valid?
      assert_nil notification.send_test_message
    end
  end
end
