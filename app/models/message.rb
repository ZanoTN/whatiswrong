# == Schema Information
#
# Table name: messages
#
#  id                        :bigint           not null, primary key
#  backtrace                 :text
#  context                   :text
#  fingerprint               :string
#  level                     :string           not null
#  message                   :string           not null
#  notification_window_start :boolean          default(FALSE), not null
#  occurred_at               :datetime         not null
#  readed_at                 :datetime
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  app_id                    :bigint           not null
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

  # The same error (see #compute_fingerprint) is notified at most once in this window:
  # the repetitions are summarized in a single notification when it ends
  NOTIFICATION_WINDOW = 15.minutes

  # Encrypted in the database (keys: config/initializers/active_record_encryption.rb), so not searchable
  encrypts :backtrace, :context

  validates :message, presence: true
  validates :level, presence: true

  def self.ransackable_attributes(_auth_object = nil)
    %w[ app_id level message occurred_at readed_at ]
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

  # Repetitions of the error that opened the window started at window_start
  def self.repeats_in_notification_window(fingerprint, window_start)
    where(fingerprint: fingerprint, notification_window_start: false)
      .where(created_at: window_start...(window_start + NOTIFICATION_WINDOW))
  end

  # Opens a notification window unless one is already open for the same error.
  # Returns true when this message must be notified now.
  def start_notification_window
    started = false

    transaction do
      # Serializes the check between concurrent jobs of the same app
      app.lock!

      open_window = Message.where(fingerprint: fingerprint, notification_window_start: true)
                           .where(created_at: (created_at - NOTIFICATION_WINDOW)..created_at)
                           .where.not(id: id)
                           .exists?
      unless open_window
        update_column(:notification_window_start, true)
        started = true
      end
    end

    started
  end

  # Sends the message through the active notifications of its app.
  # repeat_count: times the error was repeated in the notification window.
  def notify(repeat_count: 0)
    Notification.active.for_app(app).each do |notification|
      notification.send_message(self, repeat_count: repeat_count)
    rescue => e
      Rails.logger.error("Failed to send notification ##{notification.id} for message ##{id}: #{e.message}")
    end
  end

  def readed?
    !self.readed_at.nil?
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
