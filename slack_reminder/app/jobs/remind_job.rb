class RemindJob < ApplicationJob
  queue_as :default
  include SlackNotifier
  include TimeFormatHelper

  def perform(remind, duration)
    user = remind.user
    return if user.slack_member_id.blank?
    timing = duration == 0 ? "開始時刻になりました" : "#{format_duration(duration)}後に開始します"
    message = "『#{remind.title}』が#{timing}。"
    message += "\n#{remind.memo}" if remind.memo.present?
    send_slack_message(user.slack_member_id, message)
  end
end
