class Comment < ApplicationRecord
  belongs_to :user
  belongs_to :listing

  validates :body, presence: true, length: { maximum: 5_000 }
  validates :rating, inclusion: { in: 1..5, allow_nil: true }

  before_validation :normalize_rating

  private

  def normalize_rating
    self.rating = nil if rating.blank?
  end
end
