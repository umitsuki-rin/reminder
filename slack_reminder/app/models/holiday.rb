class Holiday < ApplicationRecord
  validates :date, presence: true, uniqueness: true
  validates :name, presence: true

  def self.on_date?(date)
    exists?(date: date.to_date)
  end
end
