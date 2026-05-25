class CreateGroupMemberships < ActiveRecord::Migration[7.1]
  def change
    create_table :group_memberships do |t|
      t.bigint :group_id, null: false
      t.bigint :user_id, null: false
      t.timestamps
    end
    add_index :group_memberships, [:group_id, :user_id], unique: true
  end
end
