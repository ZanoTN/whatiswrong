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
require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "a new user gets the default language and theme" do
    Setting.current.update!(language: "it", default_theme: "light")
    user = User.create!(username: "new", password: "password123")
    assert_equal "it", user.language
    assert_equal "light", user.theme
  end

  test "the last admin cannot be demoted or deleted" do
    admin = users(:admin)

    assert_not admin.update(admin: false)
    assert_not admin.reload.destroy
    assert User.exists?(admin.id)

    users(:member).update!(admin: true)
    assert admin.reload.update(admin: false)
  end
end
