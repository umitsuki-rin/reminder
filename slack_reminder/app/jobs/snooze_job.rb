class SnoozeJob < ApplicationJob
  queue_as :default
  include SlackNotifier

  def perform(remind)
    user = remind.user
    if remind.snooze_on?
      send_slack_message(user.slack_member_id, "スヌーズ: #{remind.title} ")
      SnoozeJob.set(wait: remind.snooze_time.minute).perform_later(remind)
    end
  end
end
