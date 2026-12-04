# Email sent by an email notification, through the SMTP server configured in the notification itself.
class NotificationMailer < ApplicationMailer
  def new_message
    @notification = params[:notification]
    @message = params[:message]
    @url = message_url
    @repeated = NotificationsService::Base.repeated_text(params[:repeat_count])

    I18n.with_locale(Setting.current.language) do
      mail(
        from: @notification.email_from,
        to: @notification.email_recipients,
        subject: subject,
        delivery_method_options: @notification.smtp_settings
      )
    end
  end

  private

  def subject
    subject = "[#{@message.app.name}] #{@message.level.upcase}: #{@message.message.to_s.truncate(150)}"
    @repeated ? "#{subject} (#{@repeated})" : subject
  end

  # Link to the message page; the email is still sent when the host is not configured
  def message_url
    NotificationsService::Base.get_message_url(@message)
  rescue StandardError
    nil
  end
end
