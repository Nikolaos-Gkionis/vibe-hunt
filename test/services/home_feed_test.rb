require "test_helper"

class HomeFeedTest < ActiveSupport::TestCase
  test "only Listing pro/partner rows count as paid for mixing" do
    assert HomeFeed.paid_feed_boost?(listings(:live_app))
    assert_not HomeFeed.paid_feed_boost?(Listing.new(tier: :free))
  end

  test "caps paid Listings and surfaces organic between paid slots" do
    user = users(:one)
    # All paid launches are newer than free ones — pure recency would stack paid at the top.
    free_listings = 25.times.map do |i|
      make_live_listing!(user: user, name: "Organic #{i}", tier: :free, published_at: 200.seconds.ago + i)
    end
    paid_listings = 20.times.map do |i|
      make_live_listing!(user: user, name: "Paid #{i}", tier: :pro, published_at: i.seconds.ago)
    end

    mixed = HomeFeed.mix(paid_listings + free_listings, limit: 50)
    paid_visible = mixed.count { |l| !l.free? }

    assert_operator paid_visible, :<=, HomeFeed::MAX_PAID_IN_PAGE
    assert mixed.first.free?, "newest paid should not occupy the entire top band when organic exists"
  end

  private

  def make_live_listing!(user:, name:, tier:, published_at:)
    Listing.create!(
      user: user,
      name: name,
      url: "https://example.com/#{SecureRandom.hex(4)}",
      tagline: "Tag",
      description: "Description for #{name}.",
      format_category: :web_online,
      kind: :app,
      tier: tier,
      state: :live,
      published_at: published_at,
      expires_at: 30.days.from_now
    )
  end
end
