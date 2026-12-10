# Only the first user can register, as administrator: the other users are created by an administrator.
class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  before_action :redirect_if_user_exists

  def new
    @user = User.new
  end

  def create
    @user = User.new(params.require(:user).permit(:username, :password, :password_confirmation).merge(admin: true))

    if @user.save
      start_new_session_for @user
      redirect_to root_path
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def redirect_if_user_exists
      redirect_to root_path, alert: t("custom.auth.registration_disabled") if User.exists?
    end
end
