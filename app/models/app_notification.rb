# == Schema Information
#
# Table name: app_notifications
#
#  id              :bigint           not null, primary key
#  level_error     :boolean          default(FALSE)
#  level_info      :boolean          default(FALSE)
#  level_warning   :boolean          default(FALSE)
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
class AppNotification < ApplicationRecord
  belongs_to :app
  belongs_to :notification

  def send_message(message)
    unless notification.active
      Rails.logger.info("Notification ##{id} is inactive, skipping sending message")
      return
    end

    unless level_enabled?(message.level)
      Rails.logger.info("Notification ##{id} is not configured to send #{message.level} messages, skipping")
      return
    end

    # Send message via the appropriate service
    case notification.service
    when "telegram"
      NotificationsService::Telegram.send_message(notification, message)
    when "discord"
      NotificationsService::Discord.send_message(notification, message)
    else
      raise "Unsupported notification service: #{notification.service}"
    end
  end

  private

  def level_enabled?(level)
    case level
    when "info" then level_info
    when "warning" then level_warning
    when "error" then level_error
    else false
    end
  end
end
