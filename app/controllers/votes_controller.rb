class VotesController < ApplicationController
  before_action :set_listing

  def create
    @listing.votes.create!(user: Current.user)
    redirect_back fallback_location: listing_path(@listing.slug), notice: "Vibe noted."
  rescue ActiveRecord::RecordInvalid => e
    redirect_back fallback_location: listing_path(@listing.slug), alert: e.record.errors.full_messages.to_sentence
  end

  def destroy
    vote = @listing.votes.find_by!(user: Current.user)
    vote.destroy!
    redirect_back fallback_location: listing_path(@listing.slug), notice: "Vote removed."
  end

  private

  def set_listing
    @listing = Listing.find_by!(slug: params[:listing_slug])
  end
end
