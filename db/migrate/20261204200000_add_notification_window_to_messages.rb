# Repeated errors are notified once per window (Message::NOTIFICATION_WINDOW): the fingerprint
# identifies the same error, notification_window_start marks the message that opened a window.
class AddNotificationWindowToMessages < ActiveRecord::Migration[8.1]
  def change
    add_column :messages, :fingerprint, :string
    add_column :messages, :notification_window_start, :boolean, default: false, null: false
    add_index :messages, [ :fingerprint, :created_at ]
  end
end
