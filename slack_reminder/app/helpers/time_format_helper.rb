module TimeFormatHelper
  def format_duration(duration)
    time_difference = (duration / 60).to_i
    if time_difference >= 1440
      "#{time_difference / 1440}日"
    elsif time_difference >= 60
      "#{time_difference / 60}時間"
    else
      "#{time_difference}分"
    end
  end
end
