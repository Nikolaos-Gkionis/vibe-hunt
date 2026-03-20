require "test_helper"

class CommentTest < ActiveSupport::TestCase
  test "requires body" do
    comment = Comment.new(user: users(:one), listing: listings(:live_app), body: "")
    assert_not comment.valid?
  end

  test "persists with body" do
    comment = Comment.create!(user: users(:one), listing: listings(:live_app), body: "Nice launch!")
    assert_predicate comment, :persisted?
  end

  test "accepts optional rating 1 to 5" do
    comment = Comment.create!(user: users(:one), listing: listings(:live_app), body: "Great!", rating: 5)
    assert_equal 5, comment.rating
  end

  test "rejects rating out of range" do
    comment = Comment.new(user: users(:one), listing: listings(:live_app), body: "Hmm", rating: 6)
    assert_not comment.valid?
  end

  test "allows no rating" do
    comment = Comment.create!(user: users(:one), listing: listings(:live_app), body: "Question only", rating: nil)
    assert_nil comment.rating
  end
end
