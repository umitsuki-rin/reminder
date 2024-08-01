class RemindsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_remind, only: [:show, :edit, :update, :destroy]

  def index
    @reminds = Remind.where(user_id: current_user.id).order(start_at: :desc)
  end

  def show
  end

  def new
    @remind = Remind.new
    @remind.build_reminder_time
  end

  def create
    @remind = Remind.new(remind_params.merge(user_id: current_user.id, start_at: combine_date_and_time(remind_params[:start_at_date], remind_params[:start_at_time])))
    ActiveRecord::Base.transaction do
      @remind.save!
    end
    flash[:notice] = "登録しました"
  rescue ActiveRecord::RecordInvalid => e
    flash.now[:alert] = e.record.errors.full_messages.join(", ")
    render turbo_stream: turbo_stream.update("flash", partial: "flash")
  end

  def edit
    @remind.build_reminder_time unless @remind.reminder_time
  end

  def update
    if @remind.update(remind_params.merge(start_at: combine_date_and_time(remind_params[:start_at_date], remind_params[:start_at_time])))
      flash[:notice] = "更新しました"
    else
      flash.now[:alert] = @remind.errors.full_messages.join(", ")
      respond_to do |format|
        format.turbo_stream { render turbo_stream: turbo_stream.update("flash", partial: "flash") }
      end
    end
  end

  def destroy
    @remind.destroy
    flash.now.notice = "削除しました。"
  end

  def setting
    @remind = Remind.find(current_remind.id)
  end

  private
    def set_remind
      @remind = Remind.find(params[:id])
    end

    def remind_params
      params.require(:remind).permit(
        :title, :start_at_date, :start_at_time, :snooze_flag, :snooze_time,
        reminder_time_attributes: [
          :one_min_before_flag, :three_min_before_flag, :five_min_before_flag,
          :ten_min_before_flag, :fifteen_min_before_flag, :thirty_min_before_flag,
          :one_hour_before_flag, :three_hour_before_flag, :one_day_before_flag
        ]
      )
    end

    def combine_date_and_time(date, time)
      DateTime.parse("#{date} #{time}")
    end
end
