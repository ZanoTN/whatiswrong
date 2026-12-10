# Only the first user can register: once a user exists, registration is closed.
# In production the first admin is provisioned by db/seeds.rb from ADMIN_USERNAME/ADMIN_PASSWORD;
# self-registration must then be explicitly enabled with ALLOW_FIRST_USER_REGISTRATION=true.
class RegistrationsController < ApplicationController
  allow_unauthenticated_access
  before_action :redirect_if_user_exists

  def new
    @user = User.new
  end

  def create
    registered = false

    # The singleton Setting row is used as a lock to serialize concurrent registrations.
    Setting.current.with_lock do
      if registration_allowed?
        @user = User.new(user_params)
        registered = @user.save
      end
    end

    if registered
      start_new_session_for @user
      redirect_to root_path
    else
      render :new, status: :unprocessable_entity
    end
  end

  private
    def user_params
      params.require(:user).permit(:username, :password, :password_confirmation)
    end

    def registration_allowed?
      !User.exists? && (!Rails.env.production? || ENV["ALLOW_FIRST_USER_REGISTRATION"] == "true")
    end

    def redirect_if_user_exists
      redirect_to root_path, alert: t("custom.auth.registration_disabled") unless registration_allowed?
    end
end
