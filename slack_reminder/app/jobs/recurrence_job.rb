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

    RemindScheduler.clear(remind)
    remind.update!(start_at: next_start)
    remind.reload
    RemindScheduler.schedule(remind)
  end
end
