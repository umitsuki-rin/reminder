class User < ApplicationRecord
  has_many :reminds, dependent: :destroy, foreign_key: :user_id
  has_many :owned_groups, class_name: 'Group', foreign_key: :owner_id, dependent: :destroy
  has_many :group_memberships, dependent: :destroy
  has_many :groups, through: :group_memberships

  has_secure_password

  enum default_snooze_flag: { snooze_off: 0, snooze_on: 1 }

  validates :code, presence: true, uniqueness: true
  validates :name, presence: true, uniqueness: true

  SORT_OPTIONS = %w[date_desc date_asc created_desc created_asc].freeze

  validates :default_sort, inclusion: { in: SORT_OPTIONS }

  DEFAULT_REMINDER_FLAGS = %i[
    default_one_min_before_flag
    default_three_min_before_flag
    default_five_min_before_flag
    default_ten_min_before_flag
    default_fifteen_min_before_flag
    default_thirty_min_before_flag
    default_one_hour_before_flag
    default_three_hour_before_flag
    default_one_day_before_flag
  ].freeze
end
