class CreateReminds < ActiveRecord::Migration[7.1]
  def change
    create_table :reminds do |t|
      t.bigint :user_id, null: false
      t.string :title, null: false
      t.datetime :start_at, null: false
      t.integer :snooze_flag, limit: 1
      t.integer :snooze_time
      t.timestamps
    end
  end
end
