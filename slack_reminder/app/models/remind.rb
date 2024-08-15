class Remind < ApplicationRecord
  attr_accessor :start_at_date, :start_at_time

  belongs_to :user
  has_one :reminder_time, dependent: :destroy
  has_many :remind_job_mappings, dependent: :destroy
  accepts_nested_attributes_for :reminder_time

  validates_presence_of :title
  validates_uniqueness_of :title, scope: :user_id
  validates_presence_of :snooze_time, if: :snooze_on?

  enum snooze_flag: { snooze_off: 0, snooze_on: 1 }

  def past_data?
    self.start_at < Time.now
  end

end
