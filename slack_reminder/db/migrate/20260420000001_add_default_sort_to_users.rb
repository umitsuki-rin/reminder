class AddDefaultSortToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :default_sort, :string, default: "date_desc", null: false
  end
end
