require "test_helper"

class NotificationMailerTest < ActionMailer::TestCase
  setup do
    @notification = Notification.create!(
      name: "Email team", service: "email", smtp_host: "smtp.example.test", smtp_port: "587",
      smtp_username: "user", smtp_password: "secret", smtp_security: "starttls",
      email_from: "whatiswrong@example.test", email_to: "a@example.test, b@example.test"
    )
    @message = Message.create!(app: App.system_app, level: "error", message: "boom", backtrace: "app.rb:1")
  end

  test "new_message goes to every recipient through the notification's SMTP server" do
    mail = NotificationMailer.with(notification: @notification, message: @message).new_message

    assert_equal [ "whatiswrong@example.test" ], mail.from
    assert_equal [ "a@example.test", "b@example.test" ], mail.to
    assert_equal "[WhatIsWrong] ERROR: boom", mail.subject
    assert_includes mail.text_part.body.to_s, "app.rb:1"
    assert_includes mail.html_part.body.to_s, "boom"
  end

  test "the email service delivers the email" do
    assert_emails 1 do
      NotificationsService::Email.send_message(@notification, @message)
    end
  end
end
