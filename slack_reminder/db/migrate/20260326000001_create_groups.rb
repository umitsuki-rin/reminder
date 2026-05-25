class CreateGroups < ActiveRecord::Migration[7.1]
  def change
    create_table :groups do |t|
      t.bigint :owner_id, null: false
      t.string :name, null: false
      t.timestamps
    end
  end
end
