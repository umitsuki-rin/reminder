require 'net/http'
require 'json'

class HolidayFetchJob < ApplicationJob
  queue_as :default

  # 指定年の祝日を取得してDBに保存する
  # schedule_next: trueの場合、翌年1月1日に翌年・翌々年分の取得をスケジュールする
  def perform(year = Date.current.year, schedule_next = true)
    uri = URI("https://holidays-jp.github.io/api/v1/#{year}/date.json")
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true) { |http| http.get(uri.request_uri) }
    return unless response.is_a?(Net::HTTPSuccess)

    holidays = JSON.parse(response.body)
    Holiday.transaction do
      holidays.each do |date_str, name|
        Holiday.find_or_create_by!(date: Date.parse(date_str)) do |h|
          h.name = name
        end
      end
    end

    Rails.logger.info "[HolidayFetchJob] #{year}年の祝日 #{holidays.size}件 を登録しました"

    return unless schedule_next

    next_jan1 = Time.zone.local(year + 1, 1, 1, 0, 0, 0)
    return unless next_jan1 > Time.zone.now

    # 翌年1月1日に: 翌年分（チェーン継続）と翌々年分（2年先）を取得
    HolidayFetchJob.set(wait_until: next_jan1).perform_later(year + 1, true)
    HolidayFetchJob.set(wait_until: next_jan1).perform_later(year + 2, false)
  end
end
