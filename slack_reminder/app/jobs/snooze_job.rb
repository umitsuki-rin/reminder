class SnoozeJob < ApplicationJob
  queue_as :default
  include SlackNotifier

  def perform(remind, user_id = nil)
    return unless remind.snooze_on?

    user = remind.user
    return if user.slack_member_id.blank?

    send_snooze_message(user.slack_member_id, remind.title, remind.id)

    remind.remind_job_mappings.where(job_type: 'snooze', user_id: user.id).delete_all
    job = SnoozeJob.set(wait: remind.snooze_time.minutes).perform_later(remind, user.id)
    RemindJobMapping.create!(remind_id: remind.id, job_id: job.provider_job_id, job_type: 'snooze', user_id: user.id)
  end
end
