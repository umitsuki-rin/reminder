require 'ice_nine'
require 'sidekiq/api'

module RemindScheduler
  REMIND_TIME_FLAGS = IceNine.deep_freeze({
    at_start_flag:          0,
    one_min_before_flag:    1.minute,
    three_min_before_flag:  3.minutes,
    five_min_before_flag:   5.minutes,
    ten_min_before_flag:    10.minutes,
    fifteen_min_before_flag: 15.minutes,
    thirty_min_before_flag: 30.minutes,
    one_hour_before_flag:   1.hour,
    three_hour_before_flag: 3.hours,
    one_day_before_flag:    1.day
  })

  def self.schedule(remind)
    current_time = Time.zone.now

    # 繰り返しありで start_at が過去の場合、未来の発生日まで進める
    if remind.recurring? && remind.start_at <= current_time
      loop do
        next_start = remind.next_occurrence
        break unless next_start
        break if remind.recurrence_end_date.present? && next_start.to_date > remind.recurrence_end_date
        remind.update_column(:start_at, next_start)
        remind.reload
        break if remind.start_at > current_time
      end
    end

    # 週次繰り返しで start_at の曜日が対象曜日でない場合、次の対象曜日に進める
    if remind.recurrence_type == Remind::RECURRENCE_WEEKLY &&
       !remind.recurrence_days_array.include?(remind.start_at.wday)
      next_start = remind.next_occurrence
      if next_start && (!remind.recurrence_end_date.present? || next_start.to_date <= remind.recurrence_end_date)
        remind.update_column(:start_at, next_start)
        remind.reload
      end
    end

    # 祝日スキップ設定かつ start_at が土日祝の場合、次の有効日に進める
    if remind.recurrence_skip_holidays? &&
       (Holiday.on_date?(remind.start_at.to_date) || remind.start_at.saturday? || remind.start_at.sunday?)
      next_start = remind.next_occurrence
      if next_start && (!remind.recurrence_end_date.present? || next_start.to_date <= remind.recurrence_end_date)
        remind.update_column(:start_at, next_start)
        remind.reload
      end
    end

    reminder_time = remind.reminder_time
    first_scheduled_time = nil

    REMIND_TIME_FLAGS.each do |flag, duration|
      next unless reminder_time.send(flag) == 1

      scheduled_time = remind.start_at - duration
      next unless scheduled_time > current_time

      first_scheduled_time ||= scheduled_time

      job = RemindJob.set(wait_until: scheduled_time).perform_later(remind, duration)
      RemindJobMapping.create!(remind_id: remind.id, job_id: job.provider_job_id, job_type: 'remind')
    end

    # 今回の発生分のsnoozeジョブがまだない場合のみ追加
    # DBのmappingではなくSidekiqの実ジョブで判定（古いmappingが残っていても誤検知しない）
    if remind.snooze_on? && first_scheduled_time
      has_snooze_for_this_occurrence = remind.remind_job_mappings.where(job_type: 'snooze').any? do |m|
        job = Sidekiq::ScheduledSet.new.find_job(m.job_id)
        job.present? && Time.zone.at(job.at) >= first_scheduled_time
      end

      unless has_snooze_for_this_occurrence
        # 前回発生分の古いsnoozeジョブをクリア
        remind.remind_job_mappings.where(job_type: 'snooze').each do |m|
          Sidekiq::ScheduledSet.new.find_job(m.job_id)&.delete
        end
        remind.remind_job_mappings.where(job_type: 'snooze').delete_all

        snooze_time = first_scheduled_time + remind.snooze_time.minutes
        user = remind.user
        if user.slack_member_id.present?
          job = SnoozeJob.set(wait_until: snooze_time).perform_later(remind, user.id)
          RemindJobMapping.create!(remind_id: remind.id, job_id: job.provider_job_id, job_type: 'snooze', user_id: user.id)
        end
      end
    end

    if remind.recurring? && remind.start_at > current_time
      job = RecurrenceJob.set(wait_until: remind.start_at).perform_later(remind)
      RemindJobMapping.create!(remind_id: remind.id, job_id: job.provider_job_id, job_type: 'recurrence')
    end
  end

  # 全ジョブをクリア（削除時）
  def self.clear(remind)
    remind.remind_job_mappings.each do |mapping|
      Sidekiq::ScheduledSet.new.find_job(mapping.job_id)&.delete
    end
    remind.remind_job_mappings.delete_all
  end

  # 通知・スヌーズのみクリア（繰り返しのRecurrenceJobは残す）
  def self.clear_notifications(remind)
    remind.remind_job_mappings.where(job_type: %w[remind snooze]).each do |mapping|
      Sidekiq::ScheduledSet.new.find_job(mapping.job_id)&.delete
    end
    remind.remind_job_mappings.where(job_type: %w[remind snooze]).delete_all
  end
end
