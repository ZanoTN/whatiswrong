class SendNotificationsJob < ApplicationJob
  queue_as :default

  def perform(message_id)
    Message.find_by(id: message_id)&.notify
  end
end
