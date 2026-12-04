# == Schema Information
#
# Table name: users
#
#  id              :bigint           not null, primary key
#  password_digest :string           not null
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

  # Only used to show a validation error on the change password form (settings page)
  attr_accessor :current_password

  normalizes :username, with: ->(username) { username.strip }

  validates :username, presence: true, uniqueness: true
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true
end
