class ConvertDatetimesToUtc < ActiveRecord::Migration[7.1]
  TABLES_COLUMNS = {
    reminds:             %w[start_at created_at updated_at],
    users:               %w[created_at updated_at],
    groups:              %w[created_at updated_at],
    group_memberships:   %w[created_at updated_at],
    holidays:            %w[created_at updated_at],
    reminder_times:      %w[created_at updated_at],
    remind_job_mappings: %w[created_at updated_at],
  }.freeze

  def up
    TABLES_COLUMNS.each do |table, columns|
      columns.each do |column|
        execute "UPDATE `#{table}` SET `#{column}` = DATE_SUB(`#{column}`, INTERVAL 9 HOUR)"
      end
    end
  end

  def down
    TABLES_COLUMNS.each do |table, columns|
      columns.each do |column|
        execute "UPDATE `#{table}` SET `#{column}` = DATE_ADD(`#{column}`, INTERVAL 9 HOUR)"
      end
    end
  end
end
