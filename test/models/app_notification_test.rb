require "test_helper"

class AppNotificationTest < ActiveSupport::TestCase
  setup do
    @notification = Notification.create!(name: "Telegram test", service: "telegram", chat_id: "1", bot_token: "123456:AAFakeToken0123456789abcdef")
    @app_notification = AppNotification.find_by!(app: App.system_app, notification: @notification)
    @app_notification.update!(level_info: false, level_warning: false, level_error: false)
  end

  test "does not send error messages when the error level is disabled" do
    assert_not sent?(level: "error")
  end

  test "sends only the enabled levels" do
    @app_notification.update!(level_error: true)

    assert sent?(level: "error")
    assert_not sent?(level: "warning")
    assert_not sent?(level: "info")
  end

  test "does not send when the notification is inactive" do
    @app_notification.update!(level_error: true)
    @notification.update!(active: false)

    assert_not sent?(level: "error")
  end

  private

  # Calls send_message with the Telegram service replaced by a spy
  def sent?(level:)
    sent = false
    message = Message.new(app: App.system_app, level: level, message: "boom")
    service = NotificationsService::Telegram
    original = service.method(:send_message)
    service.define_singleton_method(:send_message) { |*| sent = true }
    @app_notification.reload.send_message(message)
    sent
  ensure
    service.define_singleton_method(:send_message, original)
  end
end
