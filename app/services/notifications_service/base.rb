require "faraday"

module NotificationsService
  class Base
    # Absolute link to the message page, built from APP_HOST (config.default_host).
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

      Rails.application.routes.url_helpers.message_url(
        message,
        protocol: uri.scheme,
        host: uri.host,
        port: (uri.port unless uri.port == uri.default_port),
        script_name: uri.path.chomp("/").presence
      )
    end
  end
end
