class SendNotificationsJob < ApplicationJob
  queue_as :default

  def perform(message_id)
    message = Message.find_by(id: message_id)
    return unless message

    Notification.active.for_app(message.app).each do |notification|
      begin
        notification.send_message(message)
      rescue => e
        Rails.logger.error(
          "Failed to send notification ##{notification.id} for message ##{message.id}: #{e.message}"
        )
      end
    end
  end
end
