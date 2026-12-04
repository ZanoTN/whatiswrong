# Encrypts the backtrace and context already stored (Message now `encrypts` them).
class EncryptMessageBacktraceAndContext < ActiveRecord::Migration[8.1]
  ATTRIBUTES = %w[ backtrace context ].freeze

  class PlainMessage < ActiveRecord::Base
    self.table_name = "messages"
  end

  class EncryptedMessage < ActiveRecord::Base
    self.table_name = "messages"
    encrypts :backtrace, :context
  end

  def up
    encryptor = ActiveRecord::Encryption.encryptor

    PlainMessage.select(:id, *ATTRIBUTES).find_each do |row|
      plain = ATTRIBUTES.to_h { |attribute| [ attribute, row[attribute] ] }
                        .reject { |_, value| value.nil? || encryptor.encrypted?(value) }
      EncryptedMessage.find(row.id).update_columns(plain) if plain.any?
    end
  end

  def down
    EncryptedMessage.select(:id, *ATTRIBUTES).find_each do |row|
      PlainMessage.find(row.id).update_columns(ATTRIBUTES.to_h { |attribute| [ attribute, row[attribute] ] })
    end
  end
end
