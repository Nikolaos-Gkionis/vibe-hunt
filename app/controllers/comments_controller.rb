class CommentsController < ApplicationController
  before_action :set_listing

  def create
    @comment = @listing.comments.build(comment_params.merge(user: Current.user))
    if @comment.save
      redirect_to listing_path(@listing.slug), notice: "Comment posted."
    else
      redirect_to listing_path(@listing.slug), alert: @comment.errors.full_messages.to_sentence
    end
  end

  def destroy
    comment = @listing.comments.find(params[:id])
    unless comment.user_id == Current.user.id
      redirect_to listing_path(@listing.slug), alert: "Not your comment."
      return
    end

    comment.destroy!
    redirect_to listing_path(@listing.slug), notice: "Comment removed."
  end

  private

  def set_listing
    @listing = Listing.find_by!(slug: params[:listing_slug])
  end

  def comment_params
    params.require(:comment).permit(:body, :rating)
  end
end
