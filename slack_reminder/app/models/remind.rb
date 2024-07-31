class Remind < ApplicationRecord
  belongs_to :user
  has_one :reminder_time, dependent: :destroy
  accepts_nested_attributes_for :reminder_time

  validates_presence_of :title
  validates_presence_of :start_at

  def past_data?
    self.start_at < Time.now
  end
end
