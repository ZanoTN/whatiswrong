# Read state per user: replaces the global messages.readed_at
class CreateMessageReads < ActiveRecord::Migration[8.1]
  def up
    create_table :message_reads do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :message, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
    end
    add_index :message_reads, [ :user_id, :message_id ], unique: true

    execute <<~SQL
      INSERT INTO message_reads (user_id, message_id, created_at, updated_at)
      SELECT users.id, messages.id, messages.readed_at, messages.readed_at
      FROM messages CROSS JOIN users
      WHERE messages.readed_at IS NOT NULL
    SQL

    remove_column :messages, :readed_at
  end

  def down
    add_column :messages, :readed_at, :datetime
    execute <<~SQL
      UPDATE messages SET readed_at = reads.read_at
      FROM (SELECT message_id, MIN(created_at) AS read_at FROM message_reads GROUP BY message_id) reads
      WHERE messages.id = reads.message_id
    SQL
    drop_table :message_reads
  end
end
