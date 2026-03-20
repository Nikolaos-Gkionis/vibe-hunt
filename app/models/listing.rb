class Listing < ApplicationRecord
  belongs_to :user
  has_many :votes, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_one_attached :logo
  has_many_attached :screenshots
  has_one_attached :partner_attestation

  TIER_LIVE_DURATIONS = {
    "free" => 7.days,
    "pro" => 30.days,
    "partner" => 90.days
  }.freeze

  ALLOWED_IMAGE_TYPES = %w[image/png image/jpeg image/gif image/webp].freeze

  enum :kind, { app: "app", job: "job" }, validate: true
  enum :format_category, {
    web_online: "web_online",
    pwa: "pwa",
    desktop: "desktop",
    mobile_native: "mobile_native",
    browser_extension: "browser_extension",
    cli: "cli",
    api_only: "api_only",
    other: "other"
  }, validate: true
  enum :tier, { free: "free", pro: "pro", partner: "partner" }, validate: true
  enum :state, {
    draft: "draft",
    awaiting_payment: "awaiting_payment",
    live: "live",
    expired: "expired",
    suspended: "suspended"
  }, validate: true
  enum :stack_build, {
    not_specified: "not_specified",
    lovable: "lovable",
    bolt: "bolt",
    cursor: "cursor",
    v0: "v0",
    replit: "replit",
    windsurf: "windsurf",
    github_copilot: "github_copilot",
    chatgpt: "chatgpt",
    claude: "claude",
    antigravity: "antigravity",
    ai_other: "ai_other"
  }, validate: true, prefix: :stack

  STACK_BUILD_SELECT_OPTIONS = [
    [ "No badge", "not_specified" ],
    [ "Lovable", "lovable" ],
    [ "Bolt", "bolt" ],
    [ "Cursor", "cursor" ],
    [ "v0 (Vercel)", "v0" ],
    [ "Replit", "replit" ],
    [ "Windsurf", "windsurf" ],
    [ "AntiGravity", "antigravity" ],
    [ "ChatGPT", "chatgpt" ],
    [ "Claude", "claude" ],
    [ "Other (specify)", "ai_other" ]
  ].freeze

  validates :name, :slug, :url, presence: true
  validates :tagline, :description, presence: true, unless: :draft?
  validates :tagline, :description, presence: true, on: %i[wizard_main wizard_media publish]
  validate :partner_material_present, if: :partner?
  validate :logo_must_attach, on: %i[wizard_media publish]
  validate :logo_image_type, if: -> { logo.attached? }
  validate :screenshots_image_types
  validate :stack_build_other_present_for_ai_other

  before_validation :normalize_url
  # Always run (not only `on: :create`): `save(context: :wizard_*)` must still slug new rows.
  before_validation :assign_slug
  before_validation :normalize_stack_build_other

  scope :on_primary_feed, -> { where(state: :live).where("expires_at > ?", Time.current) }
  scope :recent_first, -> { order(Arel.sql("COALESCE(published_at, created_at) DESC")) }
  scope :in_format_category, ->(key) { where(format_category: key) }

  def average_comment_rating
    rel = comments.where.not(rating: nil)
    return nil if rel.none?

    rel.average(:rating).to_f.round(1)
  end

  def comments_with_rating_count
    comments.where.not(rating: nil).count
  end

  def to_param
    slug
  end

  def live_window
    TIER_LIVE_DURATIONS.fetch(tier)
  end

  def primary_visible?
    live? && expires_at.present? && expires_at > Time.current
  end

  def viewer_sees_archive?
    return true if expired? || suspended?
    return false unless live?

    expires_at.present? && expires_at <= Time.current
  end

  def publish_after_payment!(polar_order_id:, polar_event_id:)
    now = Time.current
    update!(
      state: :live,
      published_at: now,
      expires_at: now + live_window,
      polar_order_id: polar_order_id,
      polar_event_id: polar_event_id
    )
    VibeCheckJob.perform_later(id)
  end

  # Free tier goes live immediately—no Polar checkout or webhook.
  # Caller should assign tier / partner fields first; this persists them with the go-live timestamps.
  def publish_free_from_wizard!
    raise ArgumentError, "tier must be free" unless free?

    now = Time.current
    assign_attributes(
      state: :live,
      published_at: now,
      expires_at: now + live_window,
      polar_order_id: nil,
      polar_event_id: nil
    )
    save!(context: :publish)
    VibeCheckJob.perform_later(id)
  end

  def wizard_main_complete?
    name.present? && url.present? && tagline.present? && description.present?
  end

  def wizard_media_complete?
    logo.attached?
  end

  def polar_checkout_url
    return if free?

    template = ENV["POLAR_CHECKOUT_#{tier.upcase}"]
    return if template.blank?

    sep = template.include?("?") ? "&" : "?"
    "#{template}#{sep}listing_id=#{id}"
  end

  private

  def logo_must_attach
    errors.add(:logo, "Upload a logo for the feed.") unless logo.attached?
  end

  def assign_slug
    return if slug.present?

    base = name.to_s.parameterize.truncate(72, omission: "")
    base = "listing" if base.blank?
    self.slug = "#{base}-#{SecureRandom.hex(3)}"
  end

  def normalize_url
    self.url = url.to_s.strip
    return if url.blank?

    self.url = "https://#{url}" unless url.match?(/\Ahttps?:\/\//i)
  end

  def partner_material_present
    return if partner_attestation.attached? || partner_attestation_note.present?

    errors.add(:base, "Partner listings need an attestation note or uploaded document.")
  end

  def logo_image_type
    return if logo.content_type.in?(ALLOWED_IMAGE_TYPES)

    errors.add(:logo, "must be a PNG, JPEG, GIF, or WebP image")
  end

  def screenshots_image_types
    screenshots.attachments.each do |att|
      next if att.blob.content_type.in?(ALLOWED_IMAGE_TYPES)

      errors.add(:screenshots, "must only include PNG, JPEG, GIF, or WebP images")
      break
    end
  end

  def normalize_stack_build_other
    self.stack_build_other = stack_build_other.to_s.strip.presence
    self.stack_build_other = nil unless stack_ai_other?
  end

  def stack_build_other_present_for_ai_other
    return unless stack_ai_other?

    if stack_build_other.blank?
      errors.add(:stack_build_other, "cannot be blank when you pick Other")
    elsif stack_build_other.length > 120
      errors.add(:stack_build_other, "is too long (max 120 characters)")
    end
  end
end
