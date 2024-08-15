class User < ApplicationRecord
  has_many :reminds, dependent: :destroy, foreign_key: :user_id

  has_secure_password

  enum default_snooze_flag: { snooze_off: 0, snooze_on: 1 }

  validates_presence_of :code
  validates_uniqueness_of :code
  validates_presence_of :name
  validates_uniqueness_of :name
end
