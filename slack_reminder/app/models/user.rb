class User < ApplicationRecord
  has_many :reminds, dependent: :destroy, foreign_key: :user_id

  has_secure_password

  validates_presence_of :code
  validates_uniqueness_of :code
  validates_presence_of :name
  validates_uniqueness_of :name
end
