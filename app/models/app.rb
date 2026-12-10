# == Schema Information
#
# Table name: apps
#
#  id           :bigint           not null, primary key
#  api_key      :string           not null
#  last_used_at :datetime
#  name         :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_apps_on_api_key  (api_key) UNIQUE
#  index_apps_on_name     (name) UNIQUE
#
class App < ApplicationRecord
  SYSTEM_APP_NAME = "WhatIsWrong"

  has_many :messages, dependent: :destroy
  has_many :app_notifications, dependent: :destroy

  validates :name, presence: true, uniqueness: true, length: { minimum: 3, maximum: 50 }

  accepts_nested_attributes_for :app_notifications, allow_destroy: true

  before_create :generate_api_key

  def self.ransackable_attributes(_auth_object = nil)
    %w[ name last_used_at ]
  end

  def self.ransackable_associations(_auth_object = nil)
    []
  end

  after_create do
    # Create default notifications for the app
    Notification.all.each do |notification|
      AppNotification.create(app: self, notification: notification)
    end
  end

  def generate_api_key
    self.api_key = SecureRandom.hex(24) # 48 characters
  end

  def system_app?
    name == SYSTEM_APP_NAME
  end

  # The app that collects this application's own errors, created if missing.
  def self.system_app
    find_or_create_by!(name: SYSTEM_APP_NAME)
  end
end
