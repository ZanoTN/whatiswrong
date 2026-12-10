# Period in which a notification does not send again the error of the message that opened it:
# SendRepeatedNotificationsJob sends a summary of the repetitions when it ends.
# == Schema Information
#
# Table name: notification_windows
#
#  id              :bigint           not null, primary key
#  ends_at         :datetime         not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  message_id      :bigint           not null
#  notification_id :bigint           not null
#
# Indexes
#
#  index_notification_windows_on_message_id       (message_id)
#  index_notification_windows_on_notification_id  (notification_id)
#
# Foreign Keys
#
#  fk_rails_...  (message_id => messages.id) ON DELETE => cascade
#  fk_rails_...  (notification_id => notifications.id) ON DELETE => cascade
#
class NotificationWindow < ApplicationRecord
  belongs_to :notification
  belongs_to :message

  # Opens a window unless one is already open for the same error: returns it, or nil
  def self.open(notification, message)
    transaction do
      # Serializes the check between concurrent jobs of the same app
      message.app.lock!

      covered = where(notification: notification)
                  .where.not(ends_at: ..message.created_at)
                  .joins(:message)
                  .where(messages: { fingerprint: message.fingerprint, created_at: ..message.created_at })
                  .exists?
      create!(notification: notification, message: message, ends_at: message.created_at + Rails.configuration.x.notification_window) unless covered
    end
  end

  def repeats
    Message.where(fingerprint: message.fingerprint, created_at: message.created_at...ends_at).where.not(id: message_id)
  end
end
