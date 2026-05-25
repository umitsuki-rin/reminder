class AddSkipHolidaysToReminds < ActiveRecord::Migration[7.1]
  def change
    add_column :reminds, :recurrence_skip_holidays, :boolean, default: false, null: false
  end
end
