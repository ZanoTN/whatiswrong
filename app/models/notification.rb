require "uri"

# == Schema Information
#
# Table name: notifications
#
#  id            :bigint           not null, primary key
#  active        :boolean          default(TRUE), not null
#  configuration :jsonb            not null
#  name          :string           not null
#  service       :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class Notification < ApplicationRecord
  DISCORD_HOSTS = %w[ discord.com discordapp.com ].freeze
  TELEGRAM_TOKEN_FORMAT = /\A\d+:[A-Za-z0-9_-]+\z/

  store_accessor :configuration,
    :chat_id,
    :bot_token,
    :webhook_url

  has_many :app_notifications, dependent: :destroy

  validates :service, presence: true
  validates :name, presence: true, uniqueness: true, length: { minimum: 3, maximum: 50 }
  validate :validate_configuration

  enum :service, {
    telegram: "telegram",
    discord: "discord"
  }

  after_create do
    App.find_each do |app|
      AppNotification.create(app: app, notification: self)
    end
  end

  def self.discord_webhook_url?(value)
    uri = URI.parse(value.to_s)
    host = uri.host.to_s.downcase
    host = host.delete_prefix("www.")

    uri.scheme == "https" &&
      uri.port == 443 &&
      uri.userinfo.nil? &&
      (DISCORD_HOSTS.include?(host) || DISCORD_HOSTS.any? { |domain| host.end_with?(".#{domain}") }) &&
      uri.path.to_s.start_with?("/api/webhooks/")
  rescue URI::InvalidURIError
    false
  end

  def self.telegram_bot_token?(value)
    value.to_s.match?(TELEGRAM_TOKEN_FORMAT)
  end

  private

  def validate_configuration
    send("validate_#{service}_configuration")
  rescue NoMethodError
    errors.add(:service, :invalid)
  end

  def validate_telegram_configuration
    validates_presence_of :chat_id, :bot_token
    errors.add(:bot_token, :invalid) if bot_token.present? && !self.class.telegram_bot_token?(bot_token)
  end

  def validate_discord_configuration
    validates_presence_of :webhook_url
    errors.add(:webhook_url, :invalid) if webhook_url.present? && !self.class.discord_webhook_url?(webhook_url)
  end
end
