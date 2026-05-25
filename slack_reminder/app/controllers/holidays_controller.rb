class HolidaysController < ApplicationController
  skip_before_action :authenticate_user!

  # GET /holidays.json → { "2026-01-01": "元日", ... }
  def index
    holidays = Holiday.all.order(:date).pluck(:date, :name)
    render json: holidays.to_h { |date, name| [date.to_s, name] }
  end
end
