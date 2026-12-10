module NotificationsService
  # Generic webhook: the message as JSON, for any tool that accepts an HTTP POST
  class Webhook < Base
    def self.send_message(notification, message, repeat_count: 0)
      if notification.webhook_url.blank?
        raise ArgumentError, "Invalid Webhook notification configuration"
      end

      params = payload(message, repeat_count: repeat_count)

      if Rails.env.test? || Rails.env.development?
        Rails.logger.info("Webhook notification (test/development mode): #{params.inspect}")
        return
      end

      response = Faraday.post(notification.webhook_url, params.to_json, "Content-Type" => "application/json")
      unless response.success?
        raise "Failed to send Webhook notification: #{response.status} - #{response.body}"
      end
    end

    def self.payload(message, repeat_count: 0)
      {
        app: message.app.name,
        level: message.level,
        message: message.message,
        occurred_at: message.occurred_at.iso8601,
        url: get_message_url(message),
        repeat_count: repeat_count,
        # Sensitive keys are filtered out: the receiver is outside the application
        context: message.filtered_context,
        backtrace: message.backtrace
      }
    end
  end
end
