class SettingController < ApplicationController
  before_action :set_user

  def edit
  end

  def update
    ActiveRecord::Base.transaction do
      @user.update!(user_params)
    end
    redirect_to root_path, notice: t('.success')
  rescue ActiveRecord::RecordInvalid => e
    record_invalid_handler(e)
  end

  private

  def user_params
    params.require(:user).permit(
      :code, :name, :password, :slack_member_id,
      :auto_remind_delete_flag, :default_snooze_flag, :default_snooze_time, :default_sort,
      *User::DEFAULT_REMINDER_FLAGS
    )
  end

  def set_user
    @user = current_user
  end
end
