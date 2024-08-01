class Remind < ApplicationRecord
  attr_accessor :start_at_date, :start_at_time

  belongs_to :user
  has_one :reminder_time, dependent: :destroy
  accepts_nested_attributes_for :reminder_time

  validates_presence_of :title

  def past_data?
    self.start_at < Time.now
  end
end
