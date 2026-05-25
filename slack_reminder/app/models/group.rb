class Group < ApplicationRecord
  belongs_to :owner, class_name: 'User', foreign_key: :owner_id
  has_many :group_memberships, dependent: :destroy
  has_many :users, through: :group_memberships
  has_many :reminds, dependent: :nullify, foreign_key: :group_id

  validates :name, presence: true
  validates :name, uniqueness: { scope: :owner_id }
end
