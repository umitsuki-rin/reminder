class UsersController < ApplicationController
  before_action :authenticate_user!
  before_action :require_admin!, except: [:setting]
  before_action :set_user, only: [:show, :edit, :update, :destroy]

  def index
    @users = User.all.order(:name)
  end

  def show
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    @user.save!
    redirect_to users_path, notice: t('.success')
  rescue ActiveRecord::RecordInvalid => e
    flash.now[:alert] = e.record.errors.full_messages.join(', ')
    render :new, status: :unprocessable_entity
  end

  def edit
  end

  def update
    params[:user].delete(:password) if user_params[:password].blank?
    @user.update!(user_params)
    redirect_to users_path, notice: t('.success')
  rescue ActiveRecord::RecordInvalid => e
    flash.now[:alert] = e.record.errors.full_messages.join(', ')
    render :edit, status: :unprocessable_entity
  end

  def destroy
    @user.destroy
    redirect_to users_path, notice: t('.success')
  end

  def setting
    @user = User.find(current_user.id)
  end

  private

  def set_user
    @user = User.find(params[:id])
  end

  def user_params
    params.require(:user).permit(:code, :name, :password, :password_digest, :slack_member_id, :admin)
  end

  def require_admin!
    redirect_to root_path unless current_user&.admin?
  end
end
