# Notification configuration (bot tokens, webhook URLs, SMTP passwords) is encrypted in the database:
# the column becomes text (an encrypted value is not JSON) and the existing rows are encrypted.
class EncryptNotificationConfiguration < ActiveRecord::Migration[8.1]
  class PlainNotification < ActiveRecord::Base
    self.table_name = "notifications"
  end

  class EncryptedNotification < ActiveRecord::Base
    self.table_name = "notifications"
    serialize :configuration, coder: JSON
    encrypts :configuration
  end

  def up
    change_column_default :notifications, :configuration, from: {}, to: nil
    change_column :notifications, :configuration, :text, null: false, **cast_using("text")
    PlainNotification.reset_column_information
    EncryptedNotification.reset_column_information

    encryptor = ActiveRecord::Encryption.encryptor
    PlainNotification.select(:id, :configuration).find_each do |row|
      next if encryptor.encrypted?(row.configuration)

      EncryptedNotification.find(row.id).update_columns(configuration: JSON.parse(row.configuration.presence || "{}"))
    end
  end

  def down
    EncryptedNotification.reset_column_information
    plain = EncryptedNotification.select(:id, :configuration).map { |row| [ row.id, (row.configuration || {}).to_json ] }
    plain.each { |id, json| PlainNotification.where(id: id).update_all(configuration: json) }

    change_column :notifications, :configuration, :jsonb, null: false, **cast_using("jsonb")
    change_column_default :notifications, :configuration, from: nil, to: {}
  end

  private
    # PostgreSQL needs an explicit cast between json and text
    def cast_using(type)
      connection.adapter_name.match?(/postg/i) ? { using: "configuration::#{type}" } : {}
    end
end
