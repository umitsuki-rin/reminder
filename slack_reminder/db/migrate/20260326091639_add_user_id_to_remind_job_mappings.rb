class AddUserIdToRemindJobMappings < ActiveRecord::Migration[7.1]
  def change
    add_column :remind_job_mappings, :user_id, :integer
  end
end
