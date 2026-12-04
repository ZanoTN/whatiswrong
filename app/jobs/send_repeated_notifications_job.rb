# Runs at the end of a notification window: when the error opening it was repeated in the
# meantime, sends the last repetition once, with the number of repetitions.
class SendRepeatedNotificationsJob < ApplicationJob
  queue_as :default

  def perform(fingerprint, window_start)
    repeats = Message.repeats_in_notification_window(fingerprint, window_start)
    count = repeats.count
    return if count.zero?

    repeats.order(:created_at, :id).last.notify(repeat_count: count)
  end
end
