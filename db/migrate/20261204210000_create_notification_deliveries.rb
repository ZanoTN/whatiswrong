# Audit of the notifications sent: one row per attempt, with its outcome.
# Kept when the notification or the message is deleted (name and service are copied).
class CreateNotificationDeliveries < ActiveRecord::Migration[8.1]
  def change
    create_table :notification_deliveries do |t|
      t.references :notification, foreign_key: { on_delete: :nullify }
      t.references :message, foreign_key: { on_delete: :nullify }
      t.string :notification_name, null: false
      t.string :service, null: false
      t.string :status, null: false
      t.integer :repeat_count, default: 0, null: false
      t.text :error
      t.timestamps
    end
    add_index :notification_deliveries, :created_at
  end
end
