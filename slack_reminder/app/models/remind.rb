class Remind < ApplicationRecord
  require 'sidekiq/api'

  attr_accessor :start_at_date, :start_at_time

  belongs_to :user
  belongs_to :group, optional: true
  has_one :reminder_time, dependent: :destroy
  has_many :remind_job_mappings, dependent: :destroy
  accepts_nested_attributes_for :reminder_time

  validates :title, presence: true
  validates :title, uniqueness: { scope: :user_id }
  validates :start_at, presence: true
  validates :snooze_time, presence: true, if: :snooze_on?
  validates :recurrence_type, inclusion: { in: %w[none daily weekly monthly yearly] }
  validates :recurrence_end_date, presence: true, if: :recurring?
  validate :recurrence_days_presence, if: -> { recurrence_type == RECURRENCE_WEEKLY }

  enum snooze_flag: { snooze_off: 0, snooze_on: 1 }

  RECURRENCE_NONE    = 'none'.freeze
  RECURRENCE_DAILY   = 'daily'.freeze
  RECURRENCE_WEEKLY  = 'weekly'.freeze
  RECURRENCE_MONTHLY = 'monthly'.freeze
  RECURRENCE_YEARLY  = 'yearly'.freeze

  DAY_LABELS = [['日', 0], ['月', 1], ['火', 2], ['水', 3], ['木', 4], ['金', 5], ['土', 6]].freeze

  # recurrence_days_of_week を整数配列として返す
  def recurrence_days_array
    return [] if self[:recurrence_days_of_week].blank?
    self[:recurrence_days_of_week].split(',').map(&:to_i)
  end

  # 配列をカンマ区切り文字列で保存するカスタムセッター
  def recurrence_days_of_week=(value)
    if value.is_a?(Array)
      write_attribute(:recurrence_days_of_week, value.reject(&:blank?).map(&:to_i).sort.join(','))
    else
      write_attribute(:recurrence_days_of_week, value)
    end
  end

  def group_remind?
    group_id.present?
  end

  def created_by?(user)
    creator_id == user.id
  end

  def past_data?
    return false if recurring? && (recurrence_end_date.nil? || recurrence_end_date >= Date.today)
    start_at < Time.now
  end

  def recurring?
    recurrence_type != RECURRENCE_NONE
  end

  # 次回発生日時を計算する（祝日スキップ対応）
  def next_occurrence
    next_occurrence_after(start_at)
  end

  # 指定範囲内の全発生日時を返す（繰り返しリマインド用）
  def occurrences_between(from_date, to_date)
    return [] unless recurring?

    current = start_at

    # 日次の場合は直接 from_date 近辺まで飛ばす（大量イテレーション回避）
    if recurrence_type == RECURRENCE_DAILY && current.to_date < from_date
      days_to_skip = [(from_date - current.to_date).to_i - 1, 0].max
      current = current + days_to_skip.days
    end

    results = []
    max_iters = 1000

    while max_iters > 0
      max_iters -= 1
      break if recurrence_end_date.present? && current.to_date > recurrence_end_date
      break if current.to_date > to_date

      results << current if current.to_date >= from_date

      nxt = next_occurrence_after(current)
      break unless nxt
      break if nxt <= current
      current = nxt
    end

    results
  end

  # リマインドに紐づく全Sidekiqジョブを削除し、マッピングも削除する
  def clear_jobs!
    remind_job_mappings.each do |mapping|
      Sidekiq::ScheduledSet.new.find_job(mapping.job_id)&.delete
    end
    remind_job_mappings.delete_all
  end

  # 通知・スヌーズのみ停止（繰り返しのRecurrenceJobは残す）
  def clear_notification_jobs!
    remind_job_mappings.where(job_type: %w[remind snooze]).each do |mapping|
      Sidekiq::ScheduledSet.new.find_job(mapping.job_id)&.delete
    end
    remind_job_mappings.where(job_type: %w[remind snooze]).delete_all
  end

  # 通知対象ユーザー（常に所有者のみ）
  def target_users
    [user]
  end

  # 繰り返しのラベル（表示用）
  def recurrence_label
    case recurrence_type
    when RECURRENCE_DAILY then '毎日'
    when RECURRENCE_WEEKLY
      day_names = recurrence_days_array.map { |d| DAY_LABELS[d]&.first }.compact
      "毎週#{day_names.join('・')}"
    when RECURRENCE_MONTHLY
      if recurrence_week_of_month.to_i == 0
        "毎月#{recurrence_day_of_month}日"
      else
        week_label = recurrence_week_of_month == -1 ? '最終' : "第#{recurrence_week_of_month}"
        day_names = recurrence_days_array.map { |d| DAY_LABELS[d]&.first }.compact
        "毎月#{week_label}#{day_names.join('・')}曜日"
      end
    when RECURRENCE_YEARLY
      "毎年#{start_at.month}月#{start_at.day}日"
    else
      ''
    end
  end

  private

  def next_occurrence_after(time)
    result = case recurrence_type
    when RECURRENCE_DAILY   then time + 1.day
    when RECURRENCE_WEEKLY  then next_weekly_after(time)
    when RECURRENCE_MONTHLY then next_monthly_after(time)
    when RECURRENCE_YEARLY  then time + 1.year
    end
    return nil unless result
    return result unless recurrence_skip_holidays?

    result += 1.day while Holiday.on_date?(result.to_date) || result.saturday? || result.sunday?
    result
  end

  def next_weekly_after(time)
    days = recurrence_days_array
    return nil if days.empty?

    current_wday = time.wday
    later = days.select { |d| d > current_wday }
    days_ahead = if later.any?
      later.first - current_wday
    else
      7 - current_wday + days.min
    end
    time + days_ahead.days
  end

  def next_monthly_after(time)
    if recurrence_week_of_month.to_i == 0
      # 日付指定
      target_day = recurrence_day_of_month || start_at.day
      next_month = (time + 1.month).beginning_of_month
      last_day = next_month.end_of_month.day
      next_month.change(day: [target_day, last_day].min, hour: time.hour, min: time.min, sec: time.sec)
    else
      # 第N曜日指定（複数曜日対応）
      days = recurrence_days_array
      return nil if days.empty?

      # 同月内でtimeより後の対象日を探す
      current_month_candidates = days.filter_map { |d|
        date = nth_weekday_of_month(time.beginning_of_month, d, recurrence_week_of_month)
        date if date && date > time
      }.sort

      if current_month_candidates.any?
        current_month_candidates.first.change(hour: time.hour, min: time.min, sec: time.sec)
      else
        # 来月の対象日を探す
        next_month_first = (time + 1.month).beginning_of_month
        next_month_candidates = days.filter_map { |d|
          nth_weekday_of_month(next_month_first, d, recurrence_week_of_month)
        }.sort
        return nil if next_month_candidates.empty?
        next_month_candidates.first.change(hour: time.hour, min: time.min, sec: time.sec)
      end
    end
  end

  def nth_weekday_of_month(first_of_month, target_wday, week_num)
    first_wday = first_of_month.wday
    days_ahead = (target_wday - first_wday) % 7
    first_occurrence = first_of_month + days_ahead.days

    if week_num == -1
      # 最終週
      result = first_occurrence
      result += 7.days while result + 7.days < first_of_month.next_month
      result
    else
      candidate = first_occurrence + (week_num - 1).weeks
      candidate.month == first_of_month.month ? candidate : nil
    end
  end

  def recurrence_days_presence
    errors.add(:recurrence_days_of_week, 'を1つ以上選択してください') if recurrence_days_array.empty?
  end
end
