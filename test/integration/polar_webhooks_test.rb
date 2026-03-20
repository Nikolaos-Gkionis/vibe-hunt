require "test_helper"

class PolarWebhooksTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  test "order.paid publishes awaiting listing and enqueues vibe check" do
    listing = listings(:awaiting_app)

    assert_enqueued_with(job: VibeCheckJob, args: [ listing.id ]) do
      post webhooks_polar_path,
        params: { id: "evt_polar", type: "order.paid", data: { id: "ord_1", listing_id: listing.id } },
        as: :json
    end

    assert_response :ok
    listing.reload
    assert_predicate listing, :live?
    assert listing.expires_at.present?
    assert_equal "ord_1", listing.polar_order_id
    assert_equal "evt_polar", listing.polar_event_id
  end
end
