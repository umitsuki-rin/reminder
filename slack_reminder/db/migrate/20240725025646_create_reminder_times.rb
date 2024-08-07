class CreateReminderTimes < ActiveRecord::Migration[7.1]
  def change
    create_table :reminder_times do |t|
      t.bigint :remind_id, null: false
      t.integer :one_min_before_flag, default: 0, limit: 1
      t.integer :three_min_before_flag, default: 0, limit: 1
      t.integer :five_min_before_flag, default: 0, limit: 1
      t.integer :ten_min_before_flag, default: 0, limit: 1
      t.integer :fifteen_min_before_flag, default: 0, limit: 1
      t.integer :thirty_min_before_flag, default: 0, limit: 1
      t.integer :one_hour_before_flag, default: 0, limit: 1
      t.integer :three_hour_before_flag, default: 0, limit: 1
      t.integer :one_day_before_flag, default: 0, limit: 1
      t.timestamps
    end
  end
end
