class ListingsController < ApplicationController
  allow_unauthenticated_access only: %i[index show]
  before_action :set_listing, only: %i[show checkout simulate_payment]
  before_action :set_owned_listing, only: %i[
    edit update
    submit_main update_main
    submit_media update_media submit_review finalize_submission
  ]
  before_action :ensure_draft_wizard!, only: %i[
    submit_main update_main
    submit_media update_media submit_review finalize_submission
  ]
  before_action :ensure_development!, only: :simulate_payment

  def mine
    @listings = Current.user.listings.with_attached_logo.order(created_at: :desc)
  end

  def index
    scope = Listing.on_primary_feed.with_attached_logo.includes(:user, :votes, :comments)
    if params[:q].present?
      q = ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)
      scope = scope.where("listings.name ILIKE ? OR listings.tagline ILIKE ?", "%#{q}%", "%#{q}%")
    end
    pool = scope.recent_first.limit(HomeFeed::POOL_LIMIT).to_a
    live = HomeFeed.mix(pool, limit: 50)
    @listings = merge_ux_demo_listings(live, params[:q])
    @search_query = params[:q]
  end

  def show
    @vote = vote_for_show
    @comments = comments_for_show
  end

  def new
    @listing = Listing.new(kind: :app, tier: :free)
    @wizard_step = :main
  end

  def create
    @listing = Current.user.listings.new(listing_wizard_main_params)
    @listing.state = :draft

    if @listing.save(context: :wizard_main)
      redirect_to submit_media_listing_path(@listing.slug), notice: "Nice—now add your logo and optional screenshots."
    else
      @wizard_step = :main
      render :new, status: :unprocessable_entity
    end
  end

  def submit_main
    @wizard_step = :main
    render :submit_main
  end

  def update_main
    @listing.assign_attributes(listing_wizard_main_params)
    if @listing.save(context: :wizard_main)
      redirect_to submit_media_listing_path(@listing.slug), notice: "Basics saved."
    else
      @wizard_step = :main
      render :submit_main, status: :unprocessable_entity
    end
  end

  def submit_media
    @wizard_step = :media
  end

  def update_media
    @listing.assign_attributes(listing_wizard_media_params)
    if @listing.save(context: :wizard_media)
      redirect_to submit_review_listing_path(@listing.slug), notice: "Almost there—pick a tier and go live."
    else
      @wizard_step = :media
      render :submit_media, status: :unprocessable_entity
    end
  end

  def submit_review
    unless @listing.wizard_main_complete?
      redirect_to new_listing_path, alert: "Start with the basics first."
      return
    end
    unless @listing.wizard_media_complete?
      redirect_to submit_media_listing_path(@listing.slug), alert: "Add a logo before reviewing."
      return
    end
    @wizard_step = :review
  end

  def finalize_submission
    @listing.assign_attributes(listing_wizard_review_params)
    @wizard_step = :review

    unless @listing.valid?(:publish)
      render :submit_review, status: :unprocessable_entity
      return
    end

    if @listing.free?
      @listing.publish_free_from_wizard!
      redirect_to listing_path(@listing.slug), notice: "You’re live on the feed—no checkout needed on the free tier."
    else
      @listing.state = :awaiting_payment
      @listing.save!(context: :publish)
      redirect_to checkout_listing_path(@listing.slug), notice: "Complete checkout to publish your #{@listing.tier.humanize} listing."
    end
  end

  def edit
    if @listing.draft?
      notice = "Drafts use the step-by-step flow—pick up where you left off."
      path = if @listing.wizard_media_complete?
        submit_review_listing_path(@listing.slug)
      elsif @listing.wizard_main_complete?
        submit_media_listing_path(@listing.slug)
      else
        submit_main_listing_path(@listing.slug)
      end
      redirect_to path, notice: notice
    end
  end

  def update
    if @listing.update(listing_update_params)
      redirect_to listing_path(@listing.slug), notice: "Listing updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def checkout
    if @listing.free?
      redirect_to listing_path(@listing.slug), notice: "Free listings don’t use checkout."
      return
    end
    @checkout_url = @listing.polar_checkout_url
  end

  # Development / demo only: mimics a successful Polar webhook without leaving localhost.
  def simulate_payment
    if @listing.awaiting_payment?
      @listing.publish_after_payment!(polar_order_id: "dev-#{SecureRandom.hex(4)}", polar_event_id: "dev-#{SecureRandom.hex(8)}")
    end
    redirect_to listing_path(@listing.slug), notice: "Simulated payment—listing is live."
  end

  private

  def ensure_draft_wizard!
    unless @listing.draft?
      redirect_to listing_path(@listing.slug), alert: "That submission is already finalized."
    end
  end

  def vote_for_show
    return nil if @listing.try(:ux_demo?)
    return nil unless Current.user

    @listing.votes.find_by(user: Current.user)
  end

  def comments_for_show
    return nil unless @listing.is_a?(Listing)

    @listing.comments.includes(:user).order(created_at: :asc)
  end

  def merge_ux_demo_listings(live_rows, query = nil)
    return live_rows unless Rails.application.config.x.ux_apps_index_feed

    demos = UxAppsCatalog.apps
    if query.present?
      q = query.downcase.strip
      demos = demos.select do |u|
        u.name.downcase.include?(q) || u.tagline.to_s.downcase.include?(q)
      end
    end
    seen = live_rows.map(&:slug).to_set
    extras = demos.reject { |u| seen.include?(u.slug) }
    promoted, organic = extras.partition { |u| u.try(:promoted?) }
    live_rows + promoted + organic
  end

  def ensure_development!
    head :not_found unless Rails.env.development?
  end

  def set_listing
    @listing = Listing.with_attached_logo.with_attached_screenshots.find_by(slug: params[:slug])
    @listing ||= UxAppsCatalog.find_by_slug(params[:slug]) if Rails.application.config.x.ux_apps_index_feed
    raise ActiveRecord::RecordNotFound unless @listing
  end

  def set_owned_listing
    @listing = Current.user.listings.with_attached_logo.with_attached_screenshots.find_by!(slug: params[:slug])
  end

  def listing_wizard_main_params
    params.require(:listing).permit(
      :kind,
      :name,
      :url,
      :tagline,
      :description,
      :format_category,
      :ai_assisted,
      :ai_disclosure_note,
      :stack_build,
      :stack_build_other
    )
  end

  def listing_wizard_media_params
    params.require(:listing).permit(:logo, screenshots: [])
  end

  def listing_wizard_review_params
    params.require(:listing).permit(
      :tier,
      :partner_attestation_note,
      :partner_attestation
    )
  end

  def listing_update_params
    p = params.require(:listing).permit(
      :kind,
      :name,
      :url,
      :tagline,
      :description,
      :format_category,
      :tier,
      :ai_assisted,
      :ai_disclosure_note,
      :partner_attestation_note,
      :partner_attestation,
      :stack_build,
      :stack_build_other,
      :logo,
      screenshots: []
    )
    p = p.except(:tier) unless @listing.awaiting_payment?
    p = p.except(:logo) if p.key?(:logo) && p[:logo].blank?
    p = p.except(:partner_attestation) if p.key?(:partner_attestation) && p[:partner_attestation].blank?
    if p.key?(:screenshots) && Array(p[:screenshots]).compact_blank.empty?
      p = p.except(:screenshots)
    end
    p
  end
end
