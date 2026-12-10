# == Schema Information
#
# Table name: app_notifications
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  app_id          :bigint           not null
#  notification_id :bigint           not null
#
# Indexes
#
#  index_app_notifications_on_app_id                      (app_id)
#  index_app_notifications_on_app_id_and_notification_id  (app_id,notification_id) UNIQUE
#  index_app_notifications_on_notification_id             (notification_id)
#
# Foreign Keys
#
#  fk_rails_...  (app_id => apps.id)
#  fk_rails_...  (notification_id => notifications.id)
#
# Links an app to a notification that is not sent for every app (all_apps false).
class AppNotification < ApplicationRecord
  belongs_to :app
  belongs_to :notification

  validates :notification_id, uniqueness: { scope: :app_id }
end
