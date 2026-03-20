require "test_helper"
require "base64"
require "stringio"

class ListingTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper
  # 1×1 transparent PNG
  MIN_PNG = Base64.decode64(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
  ).freeze

  test "tier windows" do
    listing = listings(:live_app)
    assert_equal 30.days, listing.live_window

    listing.update!(tier: :free)
    assert_equal 7.days, listing.reload.live_window

    listing.update!(tier: :partner, partner_attestation_note: "Third-party pen test on file.")
    assert_equal 90.days, listing.reload.live_window
  end

  test "primary feed scope excludes expired window" do
    listing = listings(:live_app)
    listing.update!(expires_at: 1.second.ago)
    assert_not_includes Listing.on_primary_feed, listing
  end

  test "viewer_sees_archive when window elapsed but job has not run" do
    listing = listings(:live_app)
    listing.update!(expires_at: 1.minute.ago)
    assert listing.viewer_sees_archive?
  end

  test "publish_free_from_wizard! goes live without polar" do
    listing = Listing.new(
      user: users(:one),
      name: "Wizard Free Launch",
      url: "https://example.com/free-wizard",
      tagline: "Short pitch",
      description: "Longer description for the listing page.",
      format_category: :web_online,
      kind: :app,
      tier: :free,
      state: :draft
    )
    assert listing.save(context: :wizard_main), listing.errors.full_messages.join(", ")
    listing.logo.attach(io: StringIO.new(MIN_PNG), filename: "t.png", content_type: "image/png")
    assert listing.save(context: :wizard_media)
    assert listing.valid?(:publish)

    assert_enqueued_with(job: VibeCheckJob, args: [ listing.id ]) do
      listing.publish_free_from_wizard!
    end

    listing.reload
    assert listing.live?
    assert listing.published_at.present?
    assert listing.expires_at.present?
    assert_nil listing.polar_order_id
    assert_nil listing.polar_event_id
  end

  test "polar_checkout_url is nil for free tier" do
    assert_nil Listing.new(tier: :free).polar_checkout_url
  end
end
