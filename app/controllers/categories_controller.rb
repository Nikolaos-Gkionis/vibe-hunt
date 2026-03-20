class CategoriesController < ApplicationController
  allow_unauthenticated_access

  def show
    key = params[:format_category].to_s
    unless Listing.format_categories.key?(key)
      raise ActiveRecord::RecordNotFound
    end

    @format_category = key
    pool = Listing.on_primary_feed.in_format_category(key).with_attached_logo.includes(:votes, :comments)
      .recent_first.limit(HomeFeed::POOL_LIMIT).to_a
    @listings = HomeFeed.mix(pool, limit: 50)
  end
end
