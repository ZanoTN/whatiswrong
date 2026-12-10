class ExternalApiController < ApplicationController
  MAX_PAYLOAD_SIZE = 64.kilobytes
  MAX_OCCURRED_AT_AGE = 1.year
  MAX_OCCURRED_AT_FUTURE = 1.day

  allow_unauthenticated_access
  skip_before_action :verify_authenticity_token, only: [ :add_message_v1 ]
  # Order matters: reject oversized bodies before anything reads (and parses) params,
  # and rate limit by IP before the API key lookup so keys cannot be brute-forced.
  before_action :reject_large_payload, only: [ :add_message_v1 ]
  rate_limit to: 120, within: 1.minute, only: :add_message_v1,
             with: -> { render json: { error: "Too many requests" }, status: :too_many_requests }
  before_action :set_app_by_api_key, only: [ :add_message_v1 ]

  # PUT /api/v1/message
  def add_message_v1
    message_params = params.permit(:level, :message, :context, :backtrace, :occurred_at)

    if message_params[:level].blank? || message_params[:message].blank?
      return render json: { error: "Level and message are required" }, status: :bad_request
    end

    unless Message.levels.include?(message_params[:level])
      return render json: { error: "Invalid level" }, status: :bad_request
    end

    occurred_at = parsed_occurred_at(message_params[:occurred_at])
    if message_params[:occurred_at].present? && occurred_at.nil?
      return render json: { error: "Invalid occurred_at" }, status: :bad_request
    end

    message = @app.messages.new(message_params.merge(occurred_at: occurred_at || Time.current))

    if message.save
      render json: { message: "Log message created successfully" }, status: :created
    else
      render json: { error: "Failed to create log message" }, status: :unprocessable_entity
    end
  end

  private

  def reject_large_payload
    if request.content_length.to_i > MAX_PAYLOAD_SIZE
      render json: { error: "Payload too large" }, status: :payload_too_large
    end
  end

  def set_app_by_api_key
    key = params[:key]

    unless key.is_a?(String) && key.present?
      return render json: { error: "API key is required" }, status: :unauthorized
    end

    @app = App.find_by(api_key: key)

    if @app.nil?
      render json: { error: "Invalid API key" }, status: :unauthorized
    end
  end

  # Reject timestamps that are malformed, too old, or too far in the future.
  def parsed_occurred_at(value)
    return nil if value.blank?

    time = Time.iso8601(value.to_s)
    return nil unless time.between?(MAX_OCCURRED_AT_AGE.ago, MAX_OCCURRED_AT_FUTURE.from_now)

    time
  rescue ArgumentError
    nil
  end
end
