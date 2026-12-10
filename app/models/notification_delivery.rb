# One attempt to send a message through a notification, with its outcome (see Notification#send_message).
# == Schema Information
#
# Table name: notification_deliveries
#
#  id                :bigint           not null, primary key
#  error             :text
#  notification_name :string           not null
#  repeat_count      :integer          default(0), not null
#  service           :string           not null
#  status            :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  message_id        :bigint
#  notification_id   :bigint
#
# Indexes
#
#  index_notification_deliveries_on_created_at       (created_at)
#  index_notification_deliveries_on_message_id       (message_id)
#  index_notification_deliveries_on_notification_id  (notification_id)
#
# Foreign Keys
#
#  fk_rails_...  (message_id => messages.id) ON DELETE => nullify
#  fk_rails_...  (notification_id => notifications.id) ON DELETE => nullify
#
class NotificationDelivery < ApplicationRecord
  # Older deliveries are deleted by the recurring task in config/recurring.yml
  RETENTION = 30.days

  belongs_to :notification, optional: true
  belongs_to :message, optional: true

  enum :status, {
    sent: "sent",
    failed: "failed"
  }

  validates :notification_name, :service, :status, presence: true

  def self.ransackable_attributes(_auth_object = nil)
    %w[ notification_id status created_at ]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  def self.delete_expired
    where(created_at: ...RETENTION.ago).in_batches.delete_all
  end
end
