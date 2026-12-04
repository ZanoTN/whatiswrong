# == Schema Information
#
# Table name: messages
#
#  id          :bigint           not null, primary key
#  backtrace   :text
#  context     :text
#  level       :string           not null
#  message     :string           not null
#  occurred_at :datetime         not null
#  readed_at   :datetime
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  app_id      :bigint           not null
#
# Indexes
#
#  index_messages_on_app_id  (app_id)
#
# Foreign Keys
#
#  fk_rails_...  (app_id => apps.id)
#
class Message < ApplicationRecord
  belongs_to :app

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
  end

  after_create do
    update_last_used_at_app
    SendNotificationsJob.perform_later(id)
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
