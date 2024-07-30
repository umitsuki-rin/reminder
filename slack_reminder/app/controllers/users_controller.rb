class UsersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_user, only: [:show, :edit, :update, :destroy]

  def index
    @users = User.all
  end

  def show
  end

  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)
    ActiveRecord::Base.transaction do
      @user.save!
    end
    flash[:notice] = "登録しました"
  rescue ActiveRecord::RecordInvalid => e
    flash.now[:alert] = e.record.errors.full_messages.join(", ")
    render turbo_stream: turbo_stream.update("flash", partial: "flash")
  end

  def edit
  end

  def update
    if @user.update(user_params)
      flash[:notice] = "更新しました"
    else
      flash.now[:alert] = @user.errors.full_messages.join(", ")
      respond_to do |format|
        format.turbo_stream { render turbo_stream: turbo_stream.update("flash", partial: "flash") }
      end
    end
  end

  def destroy
    @user.destroy
    flash.now.notice = "削除しました。"
  end

  def setting
    @user = User.find(current_user.id)
  end

  private
    def set_user
      @user = User.find(params[:id])
    end

    def user_params
      params.require(:user).permit(:code, :name, :password, :password_digest)
    end
end
