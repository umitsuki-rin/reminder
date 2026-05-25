class AddRecurrenceDetailToReminds < ActiveRecord::Migration[7.1]
  def change
    # 毎週: 曜日ビットマスク(カンマ区切り文字列 "0,1,2,3,4,5,6")
    add_column :reminds, :recurrence_days_of_week, :text
    # 毎月: 0=日付指定 / 1-4=第1〜4週 / -1=最終週
    add_column :reminds, :recurrence_week_of_month, :integer, default: 0
    # 毎月第N曜日指定時の曜日(0=日〜6=土)
    add_column :reminds, :recurrence_day_of_week,   :integer
    # 毎月日付指定時の日(1-31)
    add_column :reminds, :recurrence_day_of_month,  :integer
    # 繰り返し終了日（繰り返し設定時は必須）
    add_column :reminds, :recurrence_end_date,       :date
  end
end
