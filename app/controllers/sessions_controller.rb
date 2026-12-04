class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  before_action :redirect_to_registration_if_no_users, only: %i[ new create ]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to new_session_path, alert: t("custom.auth.too_many_attempts") }

  def new
  end

  def create
    if (user = User.authenticate_by(params.permit(:username, :password)))
      start_new_session_for user, remember: params[:remember_me] == "1"
      redirect_to after_authentication_url
    else
      redirect_to new_session_path, alert: t("custom.auth.invalid_credentials")
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end

  private
    def redirect_to_registration_if_no_users
      redirect_to new_registration_path, alert: t("custom.auth.no_users") unless User.exists?
    end
end
