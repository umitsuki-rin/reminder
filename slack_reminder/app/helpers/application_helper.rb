module ApplicationHelper
  def turbo_stream_flash
    turbo_stream.update "flash", partial: "flash"
  end

  def reminder_flags
    [
      { name: :at_start_flag,          label: "予定時間" },
      { name: :one_min_before_flag,    label: "1分前" },
      { name: :three_min_before_flag,  label: "3分前" },
      { name: :five_min_before_flag,   label: "5分前" },
      { name: :ten_min_before_flag,    label: "10分前" },
      { name: :fifteen_min_before_flag, label: "15分前" },
      { name: :thirty_min_before_flag, label: "30分前" },
      { name: :one_hour_before_flag,   label: "1時間前" },
      { name: :three_hour_before_flag, label: "3時間前" },
      { name: :one_day_before_flag,    label: "1日前" }
    ]
  end
end
