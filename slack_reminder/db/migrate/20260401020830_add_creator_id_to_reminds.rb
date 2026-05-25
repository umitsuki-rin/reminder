class AddCreatorIdToReminds < ActiveRecord::Migration[7.1]
  def change
    add_column :reminds, :creator_id, :integer
  end
end
