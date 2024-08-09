class RemindsController < ApplicationController
  require 'ice_nine'
  require 'sidekiq/api'

  before_action :authenticate_user!
  before_action :set_remind, only: [:show, :edit, :update, :destroy]

  REMIND_TIME_FLAGS = IceNine.deep_freeze({
    one_min_before_flag: 1.minute,
    three_min_before_flag: 3.minutes,
    five_min_before_flag: 5.minutes,
    ten_min_before_flag: 10.minutes,
    fifteen_min_before_flag: 15.minutes,
    thirty_min_before_flag: 30.minutes,
    one_hour_before_flag: 1.hour,
    three_hour_before_flag: 3.hours,
    one_day_before_flag: 1.day
  })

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
    set_reminders
    flash.now[:notice] = t(".success")
  rescue ActiveRecord::RecordInvalid => e
    record_invalid_handler(e)
  end

  def edit
    @remind.build_reminder_time unless @remind.reminder_time
  end

  def update
    ActiveRecord::Base.transaction do
      @remind.update!(remind_params.merge(start_at: combine_date_and_time(remind_params[:start_at_date], remind_params[:start_at_time])))
    end
    clear_existing_jobs
    set_reminders
    flash.now[:notice] = t(".success")
  rescue ActiveRecord::RecordInvalid => e
    record_invalid_handler(e)
  end

  def destroy
    clear_existing_jobs
    @remind.destroy
    flash.now.notice = t(".success")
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
          :id, :one_min_before_flag, :three_min_before_flag, :five_min_before_flag,
          :ten_min_before_flag, :fifteen_min_before_flag, :thirty_min_before_flag,
          :one_hour_before_flag, :three_hour_before_flag, :one_day_before_flag
        ]
      )
    end

    def combine_date_and_time(date, time)
      Time.zone.parse("#{date} #{time}")
    end

    def set_reminders
      current_time = Time.zone.now
      @snoozed_flag = false
      reminder_time = @remind.reminder_time
      REMIND_TIME_FLAGS.each do |flag, duration|
        if reminder_time.send(flag) == 1
          scheduled_time = @remind.start_at - duration
          # スヌーズが有効かつスヌーズが未設定の場合
          set_snooze(scheduled_time + @remind.snooze_time.minute) if @remind.snooze_on? && !@snoozed_flag && scheduled_time > current_time
          # リマインド時間が現在より後の場合
          if scheduled_time > current_time
            job = RemindJob.set(wait_until: scheduled_time).perform_later(@remind, duration)
            RemindJobMapping.create!(remind_id: @remind.id, job_id: job.provider_job_id)
          end
        end
      end
    end

    def set_snooze(exec_time)
      job = SnoozeJob.set(wait_until: exec_time).perform_later(@remind)
      RemindJobMapping.create!(remind_id: @remind.id, job_id: job.provider_job_id)
      @snoozed_flag = true
    end

    #
    # リマインドに紐づくジョブを削除する
    #
    def clear_existing_jobs
      RemindJobMapping.where(remind_id: @remind.id).each do |job_mapping|
        Sidekiq::ScheduledSet.new.find_job(job_mapping.job_id)&.delete
      end
    end
end
