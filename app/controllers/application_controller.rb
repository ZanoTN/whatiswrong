class ApplicationController < ActionController::Base
  include Authentication

  ERROR_LOG_LIMIT = 20

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from StandardError, with: :log_error

  before_action :set_theme
  before_action :set_locale

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  def current_setting
    @current_setting ||= Setting.current
  end

  def set_theme
    @theme = current_setting&.default_theme || "dark"
  end

  def set_locale
    I18n.locale = current_setting&.language || I18n.default_locale
  end

  def log_error(error)
    unless error.instance_variable_defined?(:@logged)
      error.instance_variable_set(:@logged, true)
      create_error_message(error) if error_logging_allowed?
    end

    raise error
  end

  # Throttle error records so unauthenticated bad requests cannot flood the database.
  def error_logging_allowed?
    key = "error-log:#{request.remote_ip}:#{Time.current.to_i / 60}"
    (Rails.cache.increment(key, 1, expires_in: 2.minutes) || 1) <= ERROR_LOG_LIMIT
  end

  def create_error_message(error)
    Message.create(
      app: App.system_app,
      level: error_level(error),
      message: error.message,
      backtrace: Array(error.backtrace).join("\n"),
      occurred_at: Time.now.utc.iso8601,
      context: JSON.generate({
        url: "#{request.base_url}#{request.filtered_path}",
        method: request.request_method,
        params: filtered_params,
        # cookies: request.cookies, # Avoid logging cookies for privacy/security reasons
        headers: filtered_headers,
        ip: request.remote_ip,
        user_agent: request.user_agent
      })
    )
  end

  def filtered_params
    request.filtered_parameters
  end

  def filtered_headers
    request.headers
           .env
           .select { |k, _| k.start_with?("HTTP_") }
           .except(
             "HTTP_AUTHORIZATION",
             "HTTP_COOKIE"
           )
  end

  def error_level(error)
    case error
    when ActiveRecord::RecordNotFound,
      ActionController::BadRequest,
      ActionController::UnpermittedParameters,
      ActionController::InvalidAuthenticityToken,
      ActionController::RoutingError
      "warning"
    else
      "error"
    end
  end
end
