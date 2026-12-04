module NotificationsHelper
  # Enabled levels of a notification, e.g. "Error, Warning"
  def notification_levels(notification)
    Notification::LEVELS.select { |level| notification.level_enabled?(level) }
                        .map { |level| Notification.human_attribute_name("level_#{level}") }
                        .join(", ")
  end
end
