require 'slack-ruby-client'

module SlackNotifier
  Slack.configure do |config|
    config.token = ENV['SLACK_BOT_TOKEN']
  end

  def send_slack_message(user_id, text)
    client = Slack::Web::Client.new
    client.chat_postMessage(channel: user_id, text: text, as_user: true)
  end
end
