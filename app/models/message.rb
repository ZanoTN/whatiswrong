# == Schema Information
#
# Table name: messages
#
#  id          :bigint           not null, primary key
#  backtrace   :text
#  context     :text
#  fingerprint :string
#  level       :string           not null
#  message     :string           not null
#  occurred_at :datetime         not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  app_id      :bigint           not null
#
# Indexes
#
#  index_messages_on_app_id                      (app_id)
#  index_messages_on_fingerprint_and_created_at  (fingerprint,created_at)
#
# Foreign Keys
#
#  fk_rails_...  (app_id => apps.id)
#
class Message < ApplicationRecord
  belongs_to :app
  # Read state per user; deleted by the database (on_delete: :cascade)
  has_many :message_reads

  scope :unread_by, ->(user) { where.not(id: MessageRead.where(user_id: user).select(:message_id)) }
  # Ransack filter (q[unread]=1) for the logged-in user
  scope :unread, -> { unread_by(Current.user) }

  # Encrypted in the database (keys: config/initializers/active_record_encryption.rb), so not searchable
  encrypts :backtrace, :context

  validates :message, presence: true
  validates :level, presence: true

  def self.ransackable_attributes(_auth_object = nil)
    %w[ app_id level message occurred_at ]
  end

  def self.ransackable_scopes(_auth_object = nil)
    %w[ unread ]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  enum :level, {
    info: "info",
    warning: "warning",
    error: "error"
  }

  before_validation do
    self.context = Message.parse_json_to_string(self.context)
    self.backtrace = Message.parse_json_to_string(self.backtrace)
  end

  before_create do
    if self.occurred_at.nil?
      self.occurred_at = DateTime.now
    end
    self.fingerprint = compute_fingerprint
  end

  # Set to create messages without notifying them (demo data)
  attr_accessor :skip_notifications

  after_create do
    update_last_used_at_app
    SendNotificationsJob.perform_later(id) unless skip_notifications
  end

  # Sends the message through the active notifications of its app
  def notify
    Notification.active.for_app(app).each do |notification|
      notification.notify(self)
    rescue => e
      Rails.logger.error("Failed to send notification ##{notification.id} for message ##{id}: #{e.message}")
    end
  end

  # Pretty-printed context with the values of sensitive keys (config.filter_parameters) replaced by
  # [FILTERED], for the message page and the notifications: the database keeps the original.
  # A context that is not JSON is returned as it is.
  def filtered_context
    return "" if context.blank?

    # Wrapped so that top-level arrays (of objects) are filtered too
    JSON.pretty_generate(Message.context_filter.filter("context" => JSON.parse(context))["context"])
  rescue JSON::ParserError
    context
  end

  def self.context_filter
    @context_filter ||= ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters)
  end

  private

  # Same app, level and text: the same error
  def compute_fingerprint
    Digest::SHA256.hexdigest([ app_id, level, message ].join("\0"))
  end

  def update_last_used_at_app
    #  Prevent updating last_used_at too often
    if !app.last_used_at.nil? && app.last_used_at > 5.minutes.ago
      return
    end

    app.last_used_at = DateTime.now
    app.save(validate: false)
  end

  def self.parse_json_to_string(value)
    return nil if value.nil?

    if value.is_a?(String)
      begin
        JSON.parse(value)
        value
      rescue JSON::ParserError
        value
      end
    else
      JSON.generate(value)
    end
  end
end
