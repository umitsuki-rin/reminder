Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://redis:6379') }

  config.on(:startup) do
    require 'remind_scheduler'

    # 起動時：Redisのスケジュール済みジョブを全削除し、アクティブなリマインドを再スケジュール
    # （サーバー停止中の古いジョブが誤った時刻に実行されるのを防ぐ）
    Rails.logger.info '[Sidekiq] startup: rescheduling all active reminds'
    RemindJobMapping.delete_all
    Sidekiq::ScheduledSet.new.clear

    Remind.find_each do |remind|
      next if remind.past_data?
      RemindScheduler.schedule(remind)
    rescue => e
      Rails.logger.error "[Sidekiq startup] remind##{remind.id} schedule failed: #{e.message}"
    end

    # 当年・翌年・翌々年の祝日データがなければ即時取得（チェーンなし）
    current_year = Date.current.year
    [current_year, current_year + 1, current_year + 2].each do |year|
      unless Holiday.where(date: Date.new(year, 1, 1)..Date.new(year, 12, 31)).exists?
        HolidayFetchJob.perform_later(year, false)
      end
    end

    # 翌年1月1日に継続チェーン（翌年 + 翌々年分の取得）を起動
    next_jan1 = Time.zone.local(current_year + 1, 1, 1, 0, 0, 0)
    HolidayFetchJob.set(wait_until: next_jan1).perform_later(current_year + 1, true)

    # 自動削除ジョブを翌日深夜0時にスケジュール（重複登録を防ぐ）
    already_scheduled = Sidekiq::ScheduledSet.new.any? { |j| j.klass == "AutoDeleteJob" }
    AutoDeleteJob.set(wait_until: Time.zone.now.tomorrow.beginning_of_day).perform_later unless already_scheduled
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch('REDIS_URL', 'redis://redis:6379') }
end
