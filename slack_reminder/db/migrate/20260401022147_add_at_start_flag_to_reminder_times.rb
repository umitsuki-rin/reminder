class AddAtStartFlagToReminderTimes < ActiveRecord::Migration[7.1]
  def change
    add_column :reminder_times, :at_start_flag, :integer, limit: 1, default: 0
  end
end
