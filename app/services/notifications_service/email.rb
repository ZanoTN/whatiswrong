module NotificationsService
  class Email < Base
    def self.send_message(notification, message, repeat_count: 0)
      if notification.smtp_host.blank? || notification.email_from.blank? || notification.email_recipients.empty?
        raise ArgumentError, "Invalid Email notification configuration"
      end

      mail = NotificationMailer.with(notification: notification, message: message, repeat_count: repeat_count).new_message

      if Rails.env.development?
        Rails.logger.info("Email notification (development mode): to #{notification.email_recipients.join(', ')}, subject #{mail.subject}")
        return
      end

      mail.deliver_now
    end
  end
end
