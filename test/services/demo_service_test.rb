require "test_helper"

class DemoServiceTest < ActiveJob::TestCase
  test "generates demo data without sending notifications" do
    assert_no_enqueued_jobs(only: SendNotificationsJob) do
      capture_io { DemoService.run }
    end

    assert User.find_by(username: DemoService::USERNAME).admin?
    assert MessageRead.exists?
    assert App.exists?(name: "WhatIsWrong")
    assert_equal DemoService::APP_NAMES.size + 1, App.count
    assert_equal 6, Notification.count
    assert NotificationDelivery.sent.exists?
    assert NotificationDelivery.failed.exists?
    assert NotificationDelivery.where("repeat_count > 0").exists?
    assert_not NotificationDelivery.where(notification_name: "Old Telegram").exists?
  end
end
