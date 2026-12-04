# Delivery log: what the notifications sent and whether it worked
class NotificationDeliveriesController < ApplicationController
  def index
    @notifications = Notification.order(:name)
    @search = NotificationDelivery.ransack(params.fetch(:q, {}).permit(:status_eq, :notification_id_eq, :s))
    @search.sorts = "created_at desc" if @search.sorts.empty?
    @deliveries = @search.result.includes(message: :app).page(params[:page]).per(25)
  end
end
