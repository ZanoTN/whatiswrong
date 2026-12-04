class SendNotificationsJob < ApplicationJob
  queue_as :default

  # The same error repeated within Message::NOTIFICATION_WINDOW is not notified again:
  # SendRepeatedNotificationsJob sends a summary when the window ends.
  def perform(message_id)
    message = Message.find_by(id: message_id)
    return unless message
    return unless message.start_notification_window

    message.notify
    SendRepeatedNotificationsJob.set(wait_until: message.created_at + Message::NOTIFICATION_WINDOW)
                                .perform_later(message.fingerprint, message.created_at)
  end
end
