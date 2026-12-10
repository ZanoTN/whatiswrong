# == Schema Information
#
# Table name: notifications
#
#  id            :bigint           not null, primary key
#  active        :boolean          default(TRUE), not null
#  all_apps      :boolean          default(FALSE), not null
#  configuration :text             not null
#  group_repeats :boolean          default(TRUE), not null
#  level_error   :boolean          default(TRUE), not null
#  level_info    :boolean          default(FALSE), not null
#  level_warning :boolean          default(FALSE), not null
#  name          :string           not null
#  service       :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
require "test_helper"

class NotificationTest < ActiveSupport::TestCase
  setup do
    @notification = Notification.create!(name: "Telegram test", service: "telegram", chat_id: "1", bot_token: "token",
                                         level_error: true, level_warning: false, level_info: false)
  end

  test "requires at least one level" do
    @notification.assign_attributes(level_error: false, level_warning: false, level_info: false)
    assert_not @notification.valid?
    assert @notification.errors.of_kind?(:base, :no_levels_selected)
  end

  test "email notifications need server, sender and valid recipients" do
    notification = Notification.new(name: "Email", service: "email")
    assert_not notification.valid?
    assert_equal %i[ email_from email_to smtp_host smtp_port ], (notification.errors.attribute_names & %i[ email_from email_to smtp_host smtp_port ]).sort

    notification.assign_attributes(smtp_host: "smtp.example.test", smtp_port: "465", smtp_security: "ssl",
                                   email_from: "from@example.test", email_to: "ok@example.test, not-an-email")
    assert_not notification.valid?
    assert notification.errors.of_kind?(:email_to, :invalid)

    notification.email_to = "ok@example.test; other@example.test"
    assert notification.valid?
    assert_equal %w[ ok@example.test other@example.test ], notification.email_recipients
    assert_equal({ address: "smtp.example.test", port: 465, enable_starttls_auto: false, tls: true, open_timeout: 10, read_timeout: 10 },
                 notification.smtp_settings)
  end

  test "sends only the enabled levels" do
    assert sent?(level: "error")
    assert_not sent?(level: "warning")
    assert_not sent?(level: "info")
  end

  test "does not send when inactive" do
    @notification.update!(active: false)
    assert_not sent?(level: "error")
  end

  test "for_app returns notifications for every app plus the linked ones" do
    app = App.create!(name: "Billing")
    linked = Notification.create!(name: "Linked", service: "discord", webhook_url: "https://example.test/hook")
    global = Notification.create!(name: "Global", service: "discord", webhook_url: "https://example.test/hook", all_apps: true)
    app.notifications << linked

    assert_equal [ global, linked ].sort_by(&:id), Notification.for_app(app).order(:id).to_a
    assert_equal [ global ], Notification.for_app(App.system_app).to_a
  end

  test "new apps and notifications are not linked automatically" do
    App.create!(name: "Billing")
    Notification.create!(name: "Another", service: "discord", webhook_url: "https://example.test/hook")
    assert_equal 0, AppNotification.count
  end

  private

  # Calls send_message with the Telegram service replaced by a spy
  def sent?(level:)
    sent = false
    message = Message.new(app: App.system_app, level: level, message: "boom")
    service = NotificationsService::Telegram
    original = service.method(:send_message)
    service.define_singleton_method(:send_message) { |*| sent = true }
    @notification.reload.send_message(message)
    sent
  ensure
    service.define_singleton_method(:send_message, original)
  end

  test "stores the configuration encrypted" do
    notification = Notification.create!(name: "Discord secret", service: "discord", webhook_url: "https://discord.test/hook/secret")
    raw = Notification.connection.select_value("SELECT configuration FROM notifications WHERE id = #{notification.id}")

    assert ActiveRecord::Encryption.encryptor.encrypted?(raw)
    assert_not_includes raw, "discord.test"
    assert_equal "https://discord.test/hook/secret", notification.reload.webhook_url
  end
end
