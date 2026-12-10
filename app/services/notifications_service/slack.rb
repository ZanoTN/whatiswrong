module NotificationsService
  class Slack < Base
    def self.send_message(notification, message, repeat_count: 0)
      if notification.webhook_url.blank?
        raise ArgumentError, "Invalid Slack notification configuration"
      end

      params = payload(message, repeat_count: repeat_count)

      if Rails.env.test? || Rails.env.development?
        Rails.logger.info("Slack notification (test/development mode): #{params.inspect}")
        return
      end

      response = Faraday.post(notification.webhook_url, params.to_json, "Content-Type" => "application/json")
      unless response.success?
        raise "Failed to send Slack notification: #{response.status} - #{response.body}"
      end
    end

    def self.payload(message, repeat_count: 0)
      title = "#{message.app.name.upcase} - #{message.message}"

      summary = "*<#{get_message_url(message)}|#{escape(title.truncate(250))}>*\n" \
                "*Level:* #{message.level.upcase}\n" \
                "*Occurred at:* #{ApplicationHelper.format_datetime(message.occurred_at)}"
      if (repeated = repeated_text(repeat_count))
        summary << "\n🔁 #{escape(repeated)}"
      end

      blocks = [ section(summary) ]
      # Sensitive keys are filtered out: Slack is outside the application
      { "Context" => message.filtered_context, "Backtrace" => message.backtrace }.each do |label, text|
        # Slack rejects texts longer than 3000 characters
        blocks << section("*#{label}:*\n```#{escape(text.truncate(2500)).truncate(2900)}```") if text.present?
      end

      # "text" is what Slack shows in the push notification
      { text: escape(title.truncate(250)), blocks: blocks }
    end

    def self.section(text)
      { type: "section", text: { type: "mrkdwn", text: text } }
    end

    # The only characters Slack asks to escape
    def self.escape(text)
      text.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
    end

    private_class_method :section, :escape
  end
end
