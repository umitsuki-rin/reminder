class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  helper_method :current_user

  private

  def current_user
    begin
      @current_user ||= User.find(session[:user_id]) if session[:user_id]
    rescue ActiveRecord::RecordNotFound
      nil
    end
  end

  def authenticate_user!
    redirect_to login_path, alert: "ログインしてください" unless current_user
  end

  def record_invalid_handler(e)
    flash.now[:alert] = e.record.errors.full_messages.join(", ")
    render turbo_stream: turbo_stream.update("flash", partial: "flash")
  end
end
