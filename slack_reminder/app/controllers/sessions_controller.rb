class SessionsController < ApplicationController
  skip_before_action :authenticate_user!, only: [:new, :create]

  def new
    @user = User.new
  end

  def create
    user = authenticate(params[:user][:code], params[:user][:password])
    if user
      session[:user_id] = user.id
      flash[:notice] = "ログインしました"
      redirect_to root_path
    else
      flash.now[:alert] = t("errors.messages.login_failed")
      @user = User.new
      respond_to do |format|
        format.turbo_stream { render turbo_stream: turbo_stream.update("flash", partial: "sessions/flash") }
        format.html { render :new, status: :unprocessable_entity }
      end
    end
  end

  def destroy
    session[:user_id] = nil
    flash[:notice] = "ログアウトしました"
    redirect_to root_path
  end

  private

  def authenticate(code, password)
    user = User.find_by(code: code)
    user&.authenticate(password)
  end
end
