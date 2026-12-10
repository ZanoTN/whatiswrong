# == Schema Information
#
# Table name: settings
#
#  id            :bigint           not null, primary key
#  default_theme :string           default("dark"), not null
#  language      :string           default("en"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
class Setting < ApplicationRecord
  validates :default_theme, presence: true
  validates :language, presence: true

  enum :default_theme, { light: "light", dark: "dark" }, suffix: true
  enum :language, I18n.available_locales.map(&:to_s).index_by(&:itself), instance_methods: false, scopes: false

  before_create :ensure_singleton_instance

  # The singleton settings record, created with defaults if missing.
  def self.current
    first || create!
  end

  def self.generate_default
    if Setting.count.zero?
      Rails.logger.info "Creating default Settings record..."
      Setting.create
    end
  end

  private

  def ensure_singleton_instance
    if Setting.exists?
      raise ActiveRecord::RecordInvalid.new(self), "Only one Setting instance is allowed."
    end
  end
end
