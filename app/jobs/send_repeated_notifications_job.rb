# Runs at the end of a notification window: when the error opening it was repeated in the
# meantime, sends the last repetition once, with the number of repetitions.
class SendRepeatedNotificationsJob < ApplicationJob
  queue_as :default

  def perform(window_id)
    window = NotificationWindow.find_by(id: window_id)
    return unless window

    count = window.repeats.count
    last = window.repeats.order(:created_at, :id).last
    window.destroy
    # The notification might have been unlinked from the app in the meantime
    return unless last && Notification.for_app(last.app).exists?(window.notification_id)

    window.notification.send_message(last, repeat_count: count)
  end
end
