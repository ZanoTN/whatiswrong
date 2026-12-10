# Grouping of repeated errors becomes a setting of each notification channel, so the
# open windows are tracked per channel instead of on the message
class AddRepeatGroupingToNotifications < ActiveRecord::Migration[8.1]
  def change
    add_column :notifications, :group_repeats, :boolean, null: false, default: true

    create_table :notification_windows do |t|
      t.references :notification, null: false, foreign_key: { on_delete: :cascade }
      t.references :message, null: false, foreign_key: { on_delete: :cascade }
      t.datetime :ends_at, null: false
      t.timestamps
    end

    remove_column :messages, :notification_window_start, :boolean, null: false, default: false
  end
end
