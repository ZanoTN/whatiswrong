# Notification levels become global: each notification decides which levels it sends.
# Apps only link to notifications (app_notifications is a plain join table), or the
# notification is sent for every app when all_apps is true.
class MoveNotificationLevelsToNotifications < ActiveRecord::Migration[8.1]
  def up
    add_column :notifications, :level_error, :boolean, default: true, null: false
    add_column :notifications, :level_warning, :boolean, default: false, null: false
    add_column :notifications, :level_info, :boolean, default: false, null: false
    add_column :notifications, :all_apps, :boolean, default: false, null: false

    # Each notification gets the union of the levels its apps had enabled
    execute <<~SQL
      UPDATE notifications n SET
        level_error = COALESCE(agg.level_error, n.level_error),
        level_warning = COALESCE(agg.level_warning, n.level_warning),
        level_info = COALESCE(agg.level_info, n.level_info)
      FROM (
        SELECT notification_id,
               bool_or(level_error) AS level_error,
               bool_or(level_warning) AS level_warning,
               bool_or(level_info) AS level_info
        FROM app_notifications
        WHERE level_error OR level_warning OR level_info
        GROUP BY notification_id
      ) agg
      WHERE agg.notification_id = n.id
    SQL

    # Links with no level enabled never sent anything: they are not links
    execute <<~SQL
      DELETE FROM app_notifications
      WHERE NOT (COALESCE(level_error, false) OR COALESCE(level_warning, false) OR COALESCE(level_info, false))
    SQL

    remove_column :app_notifications, :level_error
    remove_column :app_notifications, :level_warning
    remove_column :app_notifications, :level_info
  end

  def down
    add_column :app_notifications, :level_error, :boolean, default: false
    add_column :app_notifications, :level_warning, :boolean, default: false
    add_column :app_notifications, :level_info, :boolean, default: false

    # Apps linked through all_apps get an explicit link back
    execute <<~SQL
      INSERT INTO app_notifications (app_id, notification_id, created_at, updated_at)
      SELECT a.id, n.id, NOW(), NOW()
      FROM apps a CROSS JOIN notifications n
      WHERE n.all_apps
      ON CONFLICT (app_id, notification_id) DO NOTHING
    SQL

    execute <<~SQL
      UPDATE app_notifications an SET
        level_error = n.level_error,
        level_warning = n.level_warning,
        level_info = n.level_info
      FROM notifications n
      WHERE n.id = an.notification_id
    SQL

    remove_column :notifications, :level_error
    remove_column :notifications, :level_warning
    remove_column :notifications, :level_info
    remove_column :notifications, :all_apps
  end
end
