class AddRecurrenceAndGroupToReminds < ActiveRecord::Migration[7.1]
  def change
    add_column :reminds, :group_id, :bigint
    add_column :reminds, :recurrence_type, :string, default: 'none', null: false
  end
end
