# Active Record Encryption keys (message backtrace and context are encrypted in the database).
# Derived from SECRET_KEY_BASE, so the Docker image needs no extra configuration.
# Losing or changing SECRET_KEY_BASE makes the stored backtraces and contexts unreadable.
Rails.application.configure do
  key_generator = ActiveSupport::KeyGenerator.new(secret_key_base, hash_digest_class: OpenSSL::Digest::SHA256)
  key = ->(purpose) { key_generator.generate_key("active_record_encryption/#{purpose}", 32).unpack1("H*") }

  config.active_record.encryption.primary_key = key.call("primary_key")
  config.active_record.encryption.deterministic_key = key.call("deterministic_key")
  config.active_record.encryption.key_derivation_salt = key.call("key_derivation_salt")
end
