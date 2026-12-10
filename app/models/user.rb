# == Schema Information
#
# Table name: users
#
#  id              :bigint           not null, primary key
#  admin           :boolean          default(FALSE), not null
#  language        :string
#  password_digest :string           not null
#  theme           :string
#  username        :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_users_on_username  (username) UNIQUE
#
class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  # Deleted by the database (on_delete: :cascade)
  has_many :message_reads

  # Only used to show a validation error on the change password form (settings page)
  attr_accessor :current_password

  # Personal preferences; nil falls back to the defaults (Setting)
  enum :language, I18n.available_locales.map(&:to_s).index_by(&:itself), instance_methods: false, scopes: false, validate: { allow_nil: true }
  enum :theme, { light: "light", dark: "dark" }, suffix: true, validate: { allow_nil: true }

  normalizes :username, with: ->(username) { username.strip }

  validates :username, presence: true, uniqueness: true
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true
  validate :an_admin_remains, on: :update, if: -> { admin_changed?(from: true, to: false) }

  before_create do
    self.language ||= Setting.current.language
    self.theme ||= Setting.current.default_theme
  end

  before_destroy do
    if admin? && last_admin?
      errors.add(:admin, :last_admin)
      throw :abort
    end
  end

  def self.ransackable_attributes(_auth_object = nil)
    %w[ username admin created_at ]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  private

  def an_admin_remains
    errors.add(:admin, :last_admin) if last_admin?
  end

  def last_admin?
    User.where(admin: true).where.not(id: id).none?
  end
end
