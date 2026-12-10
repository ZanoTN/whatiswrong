require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Whatiswrong
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    config.time_zone = "UTC"

    config.i18n.default_locale = :en
    config.i18n.available_locales = [ :en, :"zh-CN", :hi, :es, :fr, :ar, :bn, :pt, :ru, :ur, :it ]
    config.i18n.load_path += Dir[Rails.root.join("config", "locales", "**", "*.{rb,yml}")]

    # config.eager_load_paths << Rails.root.join("extras")

    # Public address of this application, used for the links in notifications.
    # APP_HOST is a host ("errors.example.com", "192.168.1.10:8085") or a URL ("https://errors.example.com").
    config.default_host = ENV["APP_HOST"].presence

    #  Se logger to max 25mb files with 5 rotated files
    config.logger = ActiveSupport::Logger.new(
      Rails.root.join("log", "#{Rails.env}.log"), 5,
      25 * 1024 * 1024
    )
    # Notification channels that group repeated messages send the same error at most once in this window
    config.x.notification_window = 5.minutes
  end
end
