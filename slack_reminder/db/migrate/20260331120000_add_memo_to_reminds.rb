class AddMemoToReminds < ActiveRecord::Migration[7.1]
  def change
    add_column :reminds, :memo, :text
  end
end
