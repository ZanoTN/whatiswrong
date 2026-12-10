# Single settings page: account (password), personal preferences and, for administrators, the defaults.
class SettingsController < ApplicationController
  before_action :load_page
  before_action :require_admin, only: :update_defaults

  def index
  end

  def update
    if @user.update(preferences_params)
      redirect_to settings_path, notice: t("custom.setting.message.settings_updated")
    else
      render :index, status: :unprocessable_entity
    end
  end

  def update_defaults
    if @settings.update(settings_params)
      redirect_to settings_path, notice: t("custom.setting.message.defaults_updated")
    else
      render :index, status: :unprocessable_entity
    end
  end

  def update_password
    if ApplicationHelper.is_demo_version?
      redirect_to settings_path, alert: t("custom.demo.update_profile_disabled")
      return
    end

    unless @user.authenticate(params.dig(:user, :current_password).to_s)
      @user.errors.add(:current_password, :invalid)
      return render :index, status: :unprocessable_entity
    end

    # has_secure_password silently ignores a blank password
    if password_params[:password].blank?
      @user.errors.add(:password, :blank)
      return render :index, status: :unprocessable_entity
    end

    if @user.update(password_params)
      @user.sessions.excluding(Current.session).destroy_all
      redirect_to settings_path, notice: t("custom.setting.message.password_updated")
    else
      render :index, status: :unprocessable_entity
    end
  end

  private

  def load_page
    @settings = Setting.current
    @user = Current.user
  end

  def preferences_params
    params.require(:user).permit(:language, :theme)
  end

  def settings_params
    params.require(:setting).permit(:language, :default_theme)
  end

  def password_params
    params.require(:user).permit(:password, :password_confirmation)
  end
end
