class Vote < ApplicationRecord
  belongs_to :user
  belongs_to :listing

  validates :user_id, uniqueness: { scope: :listing_id }
  validate :listing_must_be_votable, on: :create

  private

  def listing_must_be_votable
    return if listing&.primary_visible?

    errors.add(:listing, "is not open for votes.")
  end
end
