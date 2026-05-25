class CreateRemindJobMappings < ActiveRecord::Migration[7.1]
  def change
    create_table :remind_job_mappings do |t|
      t.bigint :remind_id, null: false
      t.string :job_id
      t.timestamps
    end
  end
end
