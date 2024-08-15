require 'slack-ruby-client'

class SlackController < ApplicationController
  skip_before_action :verify_authenticity_token
  skip_before_action :authenticate_user!, only: [:callback]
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

  private

  #
  # メッセージイベントかつBotからのメッセージでないかを判定
  #
  def valid_event?(event)
    event[:type] == 'message' && !event[:subtype] && event[:user] != ENV['SLACK_BOT_USER_ID']
  end

  #
  # ユーザーから来たイベントを処理する
  #
  def process_user_event(user, event)
    if event[:text].end_with?('完了')
      snooze_release(user, event[:text][0...-2])
    else
      send_slack_message(user.slack_member_id, t('errors.messages.invalid_action'))
    end
  end

  #
  # スヌーズを解除する
  #
  def snooze_release(user, remind_title)
    remind = user.reminds.find_by(title: remind_title)
    if remind
      if remind.snooze_on?
        remind.update(snooze_flag: 0, snooze_time: nil)
        send_slack_message(user.slack_member_id, t('.success', title: remind.title))
      else
        # すでにスヌーズが解除されている場合
        send_slack_message(user.slack_member_id, t('errors.messages.snooze_already_disabled', title: remind.title))
      end
    else
      # タイトルの一致するリマインドが見つからない場合
      send_slack_message(user.slack_member_id, t('errors.messages.invalid_subject'))
    end
  end
end
