class SnoozeJob < ApplicationJob
  queue_as :default
  include SlackNotifier

  def perform(remind)
    user = remind.user
    if remind.snooze_on?
      send_slack_message(user.slack_member_id, "スヌーズ: #{remind.title} ")
      job = SnoozeJob.set(wait: remind.snooze_time.minute).perform_later(remind)
      RemindJobMapping.create!(remind_id: remind.id, job_id: job.provider_job_id)
    end
  end
end
