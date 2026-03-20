module ListingsHelper
  STACK_BUILD_LABELS = {
    "lovable" => "Built with Lovable",
    "bolt" => "Built with Bolt",
    "cursor" => "Built with Cursor",
    "v0" => "Built with v0",
    "replit" => "Built with Replit",
    "windsurf" => "Built with Windsurf",
    "github_copilot" => "Built with GitHub Copilot",
    "chatgpt" => "Built with ChatGPT",
    "claude" => "Built with Claude",
    "antigravity" => "Built with AntiGravity"
  }.freeze

  STACK_BUILD_CSS = {
    "lovable" => "vh-stack-lovable",
    "bolt" => "vh-stack-bolt",
    "cursor" => "vh-stack-cursor",
    "v0" => "vh-stack-tool",
    "replit" => "vh-stack-tool",
    "windsurf" => "vh-stack-tool",
    "github_copilot" => "vh-stack-tool",
    "chatgpt" => "vh-stack-tool",
    "claude" => "vh-stack-tool",
    "antigravity" => "vh-stack-tool"
  }.freeze

  def listing_feed_url_display(raw_url)
    s = raw_url.to_s.strip
    return s if s.blank?

    u = URI.parse(s)
    u.host.presence || s.truncate(48)
  rescue URI::InvalidURIError
    s.truncate(48)
  end

  def listing_feed_icon_url(listing)
    if listing.is_a?(Listing) && listing.logo.attached?
      url = storage_attachment_variant_url(listing.logo, resize_to_limit: [ 256, 256 ])
      return url if url.present?
    end

    url = listing.try(:icon_url)
    url = nil if url.respond_to?(:blank?) && url.blank?
    return url if url.present?

    q = CGI.escape(listing.name.to_s)
    "https://ui-avatars.com/api/?background=bd93f9&color=f8f8f2&name=#{q}&size=128&bold=true"
  end

  def listing_feed_comments_count(listing)
    return listing.comments.size if listing.is_a?(Listing)
    return listing.comments_count if listing.respond_to?(:comments_count)

    0
  end

  def user_voted_on_listing?(listing)
    return false unless authenticated?
    return false unless listing.is_a?(Listing)

    uid = Current.user.id
    listing.votes.any? { |v| v.user_id == uid }
  end

  FORMAT_LABELS = {
    "web_online" => "Web",
    "pwa" => "PWA",
    "desktop" => "Desktop",
    "mobile_native" => "Mobile",
    "browser_extension" => "Extension",
    "cli" => "CLI",
    "api_only" => "API",
    "other" => "Other"
  }.freeze

  def format_category_label(key)
    FORMAT_LABELS.fetch(key.to_s, key.to_s.humanize)
  end

  # Marketing names (not Product Hunt); keep DB enum as free / pro / partner.
  def tier_marketing_name(tier)
    case tier.to_s
    when "free" then "Tier 1"
    when "pro" then "Tier 2"
    when "partner" then "Tier 3"
    else tier.to_s.humanize
    end
  end

  def tier_price_display(tier)
    case tier.to_s
    when "free" then "Free"
    when "pro" then "$20"
    when "partner" then "$99"
    end
  end

  def tier_feed_window_days(tier)
    (Listing::TIER_LIVE_DURATIONS.fetch(tier.to_s) / 1.day).to_i
  end

  def draft_submission_continue_path(listing)
    return unless listing.draft?

    if listing.wizard_media_complete?
      submit_review_listing_path(listing.slug)
    elsif listing.wizard_main_complete?
      submit_media_listing_path(listing.slug)
    else
      submit_main_listing_path(listing.slug)
    end
  end

  def tier_badge(listing)
    case listing.tier.to_s
    when "pro"
      tag.span("Verified", class: "vh-badge-pro")
    when "partner"
      tag.span("Partner", class: "vh-badge-partner")
    end
  end

  def stack_build_badge(listing)
    build = listing.stack_build.to_s
    return if build.blank? || build == "not_specified"

    if build == "ai_other"
      custom = listing.try(:stack_build_other).to_s.strip
      return if custom.blank?

      return tag.span("Built with #{custom}", class: "vh-stack-tool")
    end

    label = STACK_BUILD_LABELS[build]
    unless label
      return demo_stack_fallback_badge(listing, build) if listing.try(:ux_demo?)

      return
    end

    css = STACK_BUILD_CSS[build] || "vh-stack-tool"
    tag.span(label, class: css)
  end

  private

  def demo_stack_fallback_badge(listing, build)
    tag.span("Built with #{build.to_s.tr('_', ' ').titleize}", class: "vh-stack-tool")
  end
end
