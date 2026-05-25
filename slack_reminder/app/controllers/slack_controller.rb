require 'slack-ruby-client'

class SlackController < ApplicationController
  skip_before_action :verify_authenticity_token
  skip_before_action :authenticate_user!, only: [:callback, :receive]
  include SlackNotifier

  def callback
    case params[:type]
    when 'url_verification'
      render plain: params[:challenge]
    when 'event_callback'
      event = params[:event]
      return head :bad_request unless valid_event?(event)

      user = User.find_by(slack_member_id: event[:channel])
      if user
        process_user_event(user, event)
      else
        send_slack_message(event[:channel], t('errors.messages.user_not_found'))
      end
      head :ok
    else
      head :bad_request
    end
  end

  # Slack インタラクティブコンポーネント（ボタン）からのコールバック
  def receive
    raw = params[:payload]
    return head :bad_request if raw.blank?

    payload = JSON.parse(raw)
    case payload['type']
    when 'block_actions'
      handle_block_action(payload)
    end
    head :ok
  rescue => e
    Rails.logger.error "[SlackController#receive] #{e.class}: #{e.message}\n#{e.backtrace.first(5).join("\n")}"
    head :ok  # Slackには必ず200を返す
  end

  private

  def valid_event?(event)
    event[:type] == 'message' && !event[:subtype] && event[:user] != ENV['SLACK_BOT_USER_ID']
  end

  def process_user_event(user, event)
    if event[:text].end_with?('完了')
      remind_complete(user, event[:text][0...-2])
    else
      send_slack_message(user.slack_member_id, t('errors.messages.invalid_action'))
    end
  end

  #
  # リマインド完了処理（スヌーズ停止 + 全ジョブ停止）
  #
  def remind_complete(user, remind_title)
    remind = user.reminds.find_by(title: remind_title)
    if remind
      # 繰り返しありの場合は通知・スヌーズのみ停止し、RecurrenceJobは残す
      if remind.recurring?
        remind.clear_notification_jobs!
      else
        remind.clear_jobs!
      end
      remind.update(snooze_flag: 0)
      send_slack_message(user.slack_member_id, t('.success', title: remind.title))
    else
      send_slack_message(user.slack_member_id, t('errors.messages.invalid_subject'))
    end
  end

  #
  # Slackボタンアクションの処理
  #
  def handle_block_action(payload)
    action = payload['actions']&.first
    return unless action

    slack_user_id = payload.dig('user', 'id')
    user = User.find_by(slack_member_id: slack_user_id)
    return unless user

    case action['action_id']
    when 'stop_snooze'
      remind_id = action['value']
      remind = Remind.find_by(id: remind_id)
      return unless remind
      return unless remind.target_users.include?(user) || remind.user == user

      # このユーザーのスヌーズジョブのみキャンセル
      remind.remind_job_mappings.where(user_id: user.id).each do |m|
        Sidekiq::ScheduledSet.new.find_job(m.job_id)&.delete
      end
      remind.remind_job_mappings.where(user_id: user.id).delete_all
      send_slack_message(user.slack_member_id, t('slack.receive.stop_snooze_success', title: remind.title))
    end
  end
end
