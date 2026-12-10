class NotificationsController < ApplicationController
  before_action :set_notification, only: [ :edit, :update, :destroy, :confirm_delete, :send_test ]

  def index
    @search = Notification.ransack(params.fetch(:q, {}).permit(:name_i_cont, :s))
    @search.sorts = "name asc" if @search.sorts.empty?
    @notifications = @search.result.includes(:app_notifications).page(params[:page]).per(20)
  end

  def new
    @notification = Notification.new
    render "_modal"
  end

  def create
    @notification = Notification.new(notification_params)
    if @notification.save
      redirect_to notifications_path, notice: t("custom.notification.message.notification_created")
    else
      render "_modal", status: :unprocessable_entity
    end
  end

  def edit
    render "_modal"
  end

  def update
    # The form never shows the stored secrets: a blank one keeps the current value
    if @notification.update(notification_params.reject { |key, value| Notification::SECRET_KEYS.include?(key) && value.blank? })
      redirect_to notifications_path, notice: t("custom.notification.message.notification_updated")
    else
      render "_modal", status: :unprocessable_entity
    end
  end

  def confirm_delete
    render "_confirm_delete"
  end

  def destroy
    @notification.destroy
    redirect_to notifications_path, notice: t("custom.notification.message.notification_deleted")
  end

  def send_test
    if (error = @notification.send_test_message)
      redirect_to notifications_path, alert: t("custom.notification.message.test_failed", error: error)
    else
      redirect_to notifications_path, notice: t("custom.notification.message.test_sent", notification_title: @notification.name)
    end
  end

  private

  def notification_params
    params.require(:notification).permit(:name, :service, :active, :all_apps, :level_error, :level_warning, :level_info, :group_repeats, :chat_id, :bot_token, :webhook_url,
                                         :smtp_host, :smtp_port, :smtp_username, :smtp_password, :smtp_security, :email_from, :email_to)
  end

  def set_notification
    @notification = Notification.find(params[:id])
    if @notification.nil?
      redirect_to notifications_path, alert: t("custom.notification.message.notification_not_found")
    end
  end
end
