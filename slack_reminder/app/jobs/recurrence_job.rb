class RecurrenceJob < ApplicationJob
  require 'remind_scheduler'
  queue_as :default

  def perform(remind)
    return unless remind.recurring?

    next_start = remind.next_occurrence
    return unless next_start

    # 繰り返し終了日チェック
    if remind.recurrence_end_date.present? && next_start.to_date > remind.recurrence_end_date
      return
    end

    # snoozeジョブは現在の発生分が終わるまで残す
    remind.remind_job_mappings.where(job_type: %w[remind recurrence]).each do |m|
      Sidekiq::ScheduledSet.new.find_job(m.job_id)&.delete
    end
    remind.remind_job_mappings.where(job_type: %w[remind recurrence]).delete_all

    remind.update!(start_at: next_start)
    remind.reload
    RemindScheduler.schedule(remind)
  end
end
