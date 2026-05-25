class CreateUsers < ActiveRecord::Migration[7.1]
  def change
    create_table :users do |t|
      t.string :code, null: false
      t.string :name, null: false
      t.string :password_digest, null: false
      t.string :slack_member_id
      t.integer :auto_remind_delete_flag, default: 1, limit: 1
      t.integer :default_snooze_flag, default: 0, limit: 1
      t.integer :default_snooze_time, default: 5
      t.timestamps
    end
  end
end
