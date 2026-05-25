require 'slack-ruby-client'

module SlackNotifier
  Slack.configure do |config|
    config.token = ENV['SLACK_BOT_TOKEN']
  end

  def send_slack_message(channel_id, text)
    client = Slack::Web::Client.new
    client.chat_postMessage(channel: channel_id, text: text, as_user: true)
  end

  def send_snooze_message(channel_id, title, remind_id)
    client = Slack::Web::Client.new
    client.chat_postMessage(
      channel: channel_id,
      text: "スヌーズ: #{title}",
      as_user: true,
      blocks: [
        {
          type: 'section',
          text: { type: 'mrkdwn', text: "スヌーズ: *#{title}*" }
        },
        {
          type: 'actions',
          elements: [
            {
              type: 'button',
              text: { type: 'plain_text', text: 'スヌーズ停止', emoji: true },
              action_id: 'stop_snooze',
              value: remind_id.to_s,
              style: 'danger'
            }
          ]
        }
      ]
    )
  end
end
