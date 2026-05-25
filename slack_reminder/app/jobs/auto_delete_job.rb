class AutoDeleteJob < ApplicationJob
  queue_as :default

  def perform
    threshold = 3.days.ago

    User.where(auto_remind_delete_flag: 1).find_each do |user|
      reminds_to_delete = Remind.where(user_id: user.id).select do |r|
        if r.recurring?
          r.recurrence_end_date.present? && r.recurrence_end_date < threshold.to_date
        else
          r.start_at < threshold
        end
      end

      reminds_to_delete.each do |r|
        RemindScheduler.clear(r)
        r.destroy
      end
    end

    # 翌日の深夜0時に再スケジュール
    AutoDeleteJob.set(wait_until: Time.zone.now.tomorrow.beginning_of_day).perform_later
  end
end
