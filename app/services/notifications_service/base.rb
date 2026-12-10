require "faraday"

module NotificationsService
  class Base
    # "Repeated N times in the last M minutes", in the application language; nil when not repeated
    def self.repeated_text(repeat_count)
      return nil unless repeat_count.to_i.positive?

      I18n.with_locale(Setting.current.language) do
        I18n.t("custom.notification.repeated", count: repeat_count.to_i,
               minutes: Rails.configuration.x.notification_window.in_minutes.to_i)
      end
    end

    # Absolute link to the message page, built from APP_HOST (config.default_host); for an unsaved
    # message (the test notification) the home page.
    # Without a scheme in APP_HOST, https is used when force_ssl is on, http otherwise.
    def self.get_message_url(message)
      host = Rails.application.config.default_host
      if host.blank?
        raise "APP_HOST is not configured: set it to the public address of this application"
      end

      unless host.include?("://")
        host = "#{Rails.application.config.force_ssl ? "https" : "http"}://#{host}"
      end
      uri = URI.parse(host)

      options = {
        protocol: uri.scheme,
        host: uri.host,
        port: (uri.port unless uri.port == uri.default_port),
        script_name: uri.path.chomp("/").presence
      }
      url_helpers = Rails.application.routes.url_helpers
      message.persisted? ? url_helpers.message_url(message, **options) : url_helpers.root_url(**options)
    end
  end
end
