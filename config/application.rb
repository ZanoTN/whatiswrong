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

    # No model uses Active Storage; keep its upload routes off the attack surface.
    config.active_storage.draw_routes = false

    config.i18n.default_locale = :en
    config.i18n.available_locales = [ :en, :it ]
    config.i18n.load_path += Dir[Rails.root.join("config", "locales", "**", "*.{rb,yml}")]

    # config.eager_load_paths << Rails.root.join("extras")

    #  Se logger to max 25mb files with 5 rotated files
    config.logger = ActiveSupport::Logger.new(
      Rails.root.join("log", "#{Rails.env}.log"), 5,
      25 * 1024 * 1024
    )
  end
end
