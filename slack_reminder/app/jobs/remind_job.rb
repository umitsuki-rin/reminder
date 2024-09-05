class RemindJob < ApplicationJob
  queue_as :default
  include SlackNotifier
  include TimeFormatHelper

  def perform(remind, duration)
    user = remind.user
    time_with_unit = format_duration(duration)
    send_slack_message(user.slack_member_id, "#{remind.title} が#{time_with_unit}後に開始します。")
  end
end
