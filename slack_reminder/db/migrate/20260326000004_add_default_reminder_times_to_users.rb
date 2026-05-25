class AddDefaultReminderTimesToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :default_one_min_before_flag,    :integer, limit: 1, default: 0
    add_column :users, :default_three_min_before_flag,  :integer, limit: 1, default: 0
    add_column :users, :default_five_min_before_flag,   :integer, limit: 1, default: 0
    add_column :users, :default_ten_min_before_flag,    :integer, limit: 1, default: 0
    add_column :users, :default_fifteen_min_before_flag,:integer, limit: 1, default: 0
    add_column :users, :default_thirty_min_before_flag, :integer, limit: 1, default: 0
    add_column :users, :default_one_hour_before_flag,   :integer, limit: 1, default: 0
    add_column :users, :default_three_hour_before_flag, :integer, limit: 1, default: 0
    add_column :users, :default_one_day_before_flag,    :integer, limit: 1, default: 0
  end
end
