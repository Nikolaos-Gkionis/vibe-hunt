class VibeCheckJob < ApplicationJob
  queue_as :default

  def perform(listing_id)
    listing = Listing.find_by(id: listing_id)
    return unless listing

    result = VibeCheck.run(listing.url)
    listing.update!(
      vibe_check_status: result.ok ? "passed" : "failed",
      vibe_check_result: result.to_json
    )
  end
end
