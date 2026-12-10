require "test_helper"

class LocalesTest < ActiveSupport::TestCase
  PLURAL_KEYS = %w[zero one two few many other].freeze

  test "every language has the same keys and interpolations as English" do
    english = entries("en")

    I18n.available_locales.map(&:to_s).each do |locale|
      translated = entries(locale)
      assert_equal english.keys.sort, translated.keys.sort, locale
      english.each { |key, variables| assert_empty translated[key] - variables - [ "count" ], "#{locale}: #{key}" }
    end
  end

  private

  # { "custom.auth.login" => [ interpolation names ] }, plural forms merged into their parent key
  def entries(locale)
    Dir[Rails.root.join("config/locales/*.#{locale}.yml")].reduce({}) do |result, file|
      result.merge(flatten(YAML.load_file(file).fetch(locale)))
    end
  end

  def flatten(hash, prefix = nil)
    hash.each_with_object({}) do |(key, value), result|
      path = [ prefix, key ].compact.join(".")
      if value.is_a?(Hash) && !(value.keys - PLURAL_KEYS).empty?
        result.merge!(flatten(value, path))
      else
        result[path] = Array(value.is_a?(Hash) ? value.values : value).join(" ").scan(/%\{(\w+)\}/).flatten.uniq
      end
    end
  end
end
