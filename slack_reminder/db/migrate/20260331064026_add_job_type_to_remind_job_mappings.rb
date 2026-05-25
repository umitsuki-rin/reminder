class AddJobTypeToRemindJobMappings < ActiveRecord::Migration[7.1]
  def change
    add_column :remind_job_mappings, :job_type, :string
  end
end
