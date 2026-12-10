# User management, administrators only. Every user sees the same data.
class UsersController < ApplicationController
  before_action :require_admin
  before_action :block_in_demo, only: [ :create, :update, :destroy ]
  before_action :set_user, only: [ :edit, :update, :destroy, :confirm_destroy ]

  def index
    @search = User.ransack(params.fetch(:q, {}).permit(:username_i_cont, :s))
    @search.sorts = "username asc" if @search.sorts.empty?
    @users = @search.result.page(params[:page]).per(20)
  end

  def new
    @user = User.new
    render "_modal"
  end

  def create
    @user = User.new(user_params)
    if @user.save
      redirect_to users_path, notice: t("custom.user.message.user_created")
    else
      render "_modal", status: :unprocessable_entity
    end
  end

  def edit
    render "_modal"
  end

  def update
    # A blank password keeps the current one (has_secure_password ignores it)
    if @user.update(user_params)
      @user.sessions.excluding(Current.session).destroy_all if @user.password_digest_previously_changed?
      redirect_to users_path, notice: t("custom.user.message.user_updated")
    else
      render "_modal", status: :unprocessable_entity
    end
  end

  def confirm_destroy
  end

  def destroy
    if @user == Current.user
      redirect_to users_path, alert: t("custom.user.message.cannot_delete_yourself")
    elsif @user.destroy
      redirect_to users_path, notice: t("custom.user.message.user_deleted")
    else
      redirect_to users_path, alert: @user.errors.full_messages.to_sentence
    end
  end

  private

  def user_params
    permitted = [ :username, :password, :password_confirmation ]
    # Administrators cannot change their own role
    permitted << :admin unless @user == Current.user
    params.require(:user).permit(permitted)
  end

  def set_user
    @user = User.find_by(id: params[:id])
    redirect_to users_path, alert: t("custom.user.message.user_not_found") if @user.nil?
  end

  def block_in_demo
    redirect_to users_path, alert: t("custom.demo.users_disabled") if ApplicationHelper.is_demo_version?
  end
end
