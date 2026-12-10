# == Schema Information
#
# Table name: notifications
#
#  id            :bigint           not null, primary key
#  active        :boolean          default(TRUE), not null
#  configuration :jsonb            not null
#  name          :string           not null
#  service       :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
require "test_helper"

class NotificationTest < ActiveSupport::TestCase
  test "discord webhook must be an https Discord URL" do
    notification = Notification.new(name: "Discord test", service: "discord",
      webhook_url: "http://169.254.169.254/latest/meta-data")

    assert_not notification.valid?
    assert notification.errors[:webhook_url].any?

    notification.webhook_url = "https://discord.com/api/webhooks/123/abc"
    assert notification.valid?
  end

  test "telegram bot token cannot alter the request URL" do
    notification = Notification.new(name: "Telegram test", service: "telegram",
      chat_id: "1", bot_token: "evil@attacker.example/x")

    assert_not notification.valid?
    assert notification.errors[:bot_token].any?
  end
end
