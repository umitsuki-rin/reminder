class ChangeDefaultSortDefaultToDateAsc < ActiveRecord::Migration[7.1]
  def change
    change_column_default :users, :default_sort, from: "date_desc", to: "date_asc"
    User.where(default_sort: "date_desc").update_all(default_sort: "date_asc")
  end
end
