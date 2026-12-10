# == Schema Information
#
# Table name: notifications
#
#  id            :bigint           not null, primary key
#  active        :boolean          default(TRUE), not null
#  all_apps      :boolean          default(FALSE), not null
#  configuration :text             not null
#  group_repeats :boolean          default(TRUE), not null
#  level_error   :boolean          default(TRUE), not null
#  level_info    :boolean          default(FALSE), not null
#  level_warning :boolean          default(FALSE), not null
#  name          :string           not null
#  service       :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class Notification < ApplicationRecord
  # Holds bot tokens, webhook URLs and SMTP passwords: encrypted in the database
  # (keys: config/initializers/active_record_encryption.rb)
  serialize :configuration, coder: JSON
  encrypts :configuration
  attribute :configuration, default: -> { {} }

  store_accessor :configuration,
    :chat_id,
    :bot_token,
    :webhook_url,
    :smtp_host,
    :smtp_port,
    :smtp_username,
    :smtp_password,
    :smtp_security,
    :email_from,
    :email_to

  LEVELS = %w[ error warning info ].freeze
  SMTP_SECURITIES = %w[ starttls ssl none ].freeze

  has_many :app_notifications, dependent: :destroy
  has_many :apps, through: :app_notifications
  has_many :deliveries, class_name: "NotificationDelivery"
  # Deleted by the database (on_delete: :cascade)
  has_many :windows, class_name: "NotificationWindow"

  validates :service, presence: true
  validates :name, presence: true, uniqueness: true, length: { minimum: 3, maximum: 50 }
  validate :validate_configuration
  validate :validate_levels

  enum :service, {
    telegram: "telegram",
    discord: "discord",
    email: "email",
    slack: "slack",
    webhook: "webhook"
  }

  def self.ransackable_attributes(_auth_object = nil)
    %w[ name service active ]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  scope :active, -> { where(active: true) }

  # Notifications that receive the messages of the given app: the ones sent for
  # every app plus the ones linked to it
  def self.for_app(app)
    where(all_apps: true).or(where(id: AppNotification.where(app: app).select(:notification_id)))
  end

  # Recipients of an email notification: email_to is a comma separated list
  def email_recipients
    email_to.to_s.split(/[,;\s]+/).compact_blank
  end

  # Delivery settings of an email notification, for ActionMailer
  def smtp_settings
    {
      address: smtp_host,
      port: smtp_port.to_i,
      user_name: smtp_username.presence,
      password: smtp_password.presence,
      authentication: (smtp_username.present? ? :plain : nil),
      enable_starttls_auto: smtp_security.blank? || smtp_security == "starttls",
      tls: smtp_security == "ssl",
      open_timeout: 10,
      read_timeout: 10
    }.compact
  end

  def level_enabled?(level)
    LEVELS.include?(level.to_s) && public_send("level_#{level}")
  end

  # Sends a new message; when group_repeats is on, the same error is sent at most once every
  # config.x.notification_window and the repetitions are summarized at the end
  def notify(message)
    return unless level_enabled?(message.level)

    if group_repeats?
      window = NotificationWindow.open(self, message)
      return unless window

      SendRepeatedNotificationsJob.set(wait_until: window.ends_at).perform_later(window.id)
    end

    send_message(message)
  end

  def send_message(message, repeat_count: 0)
    unless active
      Rails.logger.info("Notification ##{id} is inactive, skipping sending message")
      return
    end

    unless level_enabled?(message.level)
      Rails.logger.info("Notification ##{id} is not configured to send #{message.level} messages, skipping")
      return
    end

    delivery = deliveries.build(message: message, notification_name: name, service: service, repeat_count: repeat_count)
    begin
      deliver(message, repeat_count: repeat_count)
      delivery.update!(status: :sent)
    rescue => e
      delivery.update!(status: :failed, error: filter_secrets(e.message).truncate(2000))
      raise
    end
  end

  # Sends a sample message to check the configuration, even when the notification is inactive or
  # the info level is off; it is not recorded in the delivery log.
  # Returns nil when sent, otherwise the error (with the credentials hidden).
  def send_test_message
    deliver(test_message)
    nil
  rescue => e
    filter_secrets(e.message).truncate(500)
  end

  private

  def deliver(message, repeat_count: 0)
    # The demo credentials are public: no outbound requests to user supplied hosts
    raise I18n.t("custom.demo.notifications_disabled") if ApplicationHelper.is_demo_version?

    case service
    when "telegram"
      NotificationsService::Telegram.send_message(self, message, repeat_count: repeat_count)
    when "discord"
      NotificationsService::Discord.send_message(self, message, repeat_count: repeat_count)
    when "email"
      NotificationsService::Email.send_message(self, message, repeat_count: repeat_count)
    when "slack"
      NotificationsService::Slack.send_message(self, message, repeat_count: repeat_count)
    when "webhook"
      NotificationsService::Webhook.send_message(self, message, repeat_count: repeat_count)
    else
      raise "Unsupported notification service: #{service}"
    end
  end

  # Unsaved message: the services link it to the home page (see NotificationsService::Base.get_message_url)
  def test_message
    text = I18n.with_locale(Setting.current.language) { I18n.t("custom.notification.test_message") }
    Message.new(app: App.new(name: "WhatIsWrong"), level: "info", message: text, occurred_at: Time.current)
  end

  SECRET_KEYS = %w[ bot_token webhook_url smtp_password ].freeze

  # Error messages are shown in the delivery log: hide the credentials they might contain
  def filter_secrets(text)
    SECRET_KEYS.filter_map { |key| configuration[key].presence }
               .reduce(text.to_s) { |filtered, secret| filtered.gsub(secret, "[FILTERED]") }
  end

  def validate_levels
    errors.add(:base, :no_levels_selected) unless LEVELS.any? { |level| public_send("level_#{level}") }
  end

  def validate_configuration
    send("validate_#{service}_configuration")
  rescue NoMethodError
    errors.add(:service, :invalid)
  end

  def validate_telegram_configuration
    validates_presence_of :chat_id, :bot_token
  end

  def validate_discord_configuration
    validates_presence_of :webhook_url
  end

  def validate_slack_configuration
    validates_presence_of :webhook_url
  end

  def validate_webhook_configuration
    validates_presence_of :webhook_url
  end

  def validate_email_configuration
    validates_presence_of :smtp_host, :smtp_port, :email_from, :email_to
    validates_numericality_of :smtp_port, only_integer: true, greater_than: 0, less_than: 65_536, allow_blank: true
    validates_inclusion_of :smtp_security, in: SMTP_SECURITIES, allow_blank: true
    validates_format_of :email_from, with: URI::MailTo::EMAIL_REGEXP, allow_blank: true
    if email_recipients.any? { |address| !address.match?(URI::MailTo::EMAIL_REGEXP) }
      errors.add(:email_to, :invalid)
    end
  end
end
