require "test_helper"

class VoteTest < ActiveSupport::TestCase
  test "cannot vote when listing is not primary visible" do
    listing = listings(:awaiting_app)
    user = users(:one)

    vote = Vote.new(user: user, listing: listing)
    assert_not vote.valid?
  end
end
