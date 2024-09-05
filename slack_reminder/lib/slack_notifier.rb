require 'slack-ruby-client'

module SlackNotifier
  Slack.configure do |config|
    config.token = ENV['SLACK_BOT_TOKEN']
  end

  def send_slack_message(channel_id, text)
    client = Slack::Web::Client.new
    client.chat_postMessage(channel: channel_id, text: text, as_user: true)
  end
end
