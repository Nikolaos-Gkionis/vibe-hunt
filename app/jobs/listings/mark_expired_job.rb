module Listings
  class MarkExpiredJob < ApplicationJob
    queue_as :default

    def perform
      Listing.where(state: :live).where.not(expires_at: nil).where("expires_at <= ?", Time.current).find_each do |listing|
        listing.update!(state: :expired)
      end
    end
  end
end
