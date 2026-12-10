class AppsController < ApplicationController
  before_action :set_app, only: [ :edit, :update, :destroy, :regenerate_api_key, :confirm_regenerate_api_key, :confirm_destroy ]
  before_action :protect_system_app, only: [ :update, :destroy, :regenerate_api_key, :confirm_regenerate_api_key, :confirm_destroy ]

  def index
    q = params[:q]
    @search = App.ransack(q.respond_to?(:permit) ? q.permit(:name_i_cont, :s) : {})
    @search.sorts = "name asc" if @search.sorts.empty?
    @apps = @search.result.page(params[:page]).per(20)

    # Message stats for the apps on this page: { [app_id, level] => count } and { app_id => count }
    app_ids = @apps.map(&:id)
    @level_counts = Message.where(app_id: app_ids, occurred_at: 30.days.ago..).group(:app_id, :level).count
    @unread_counts = Message.where(app_id: app_ids, readed_at: nil).group(:app_id).count
  end

  def edit
  end

  def update
    if @app.update(app_params)
      redirect_to edit_app_path(@app), notice: t("custom.app.message.app_updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def new
    @app = App.new
    render "_modal"
  end

  def create
    @app = App.new(app_params)
    if @app.save
      redirect_to edit_app_path(@app), notice: t("custom.app.message.app_created")
    else
      render "_modal", status: :unprocessable_entity
    end
  end

  def confirm_destroy
  end

  def destroy
    @app.destroy
    redirect_to apps_path, notice: t("custom.app.message.app_deleted")
  end

  def confirm_regenerate_api_key
  end

  def regenerate_api_key
    @app.generate_api_key
    if @app.save
      flash[:notice] = t("custom.app.message.api_key_regenerated")
    else
      flash[:alert] = t("custom.app.message.api_key_not_regenerated")
    end
    redirect_to edit_app_path(@app)
  end

  private

  def app_params
    params.require(:app).permit(:name, app_notifications_attributes: [ :id, :level_info, :level_warning, :level_error ])
  end

  def set_app
    @app = App.find_by(id: params[:id])
    if @app.nil?
      redirect_to apps_path, alert: t("custom.app.message.app_not_found")
    end
  end

  def protect_system_app
    if @app&.system_app?
      redirect_to apps_path, alert: t("custom.app.message.system_app_protected")
    end
  end
end
