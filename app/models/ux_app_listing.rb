# frozen_string_literal: true

# Read-only stand-in for +Listing+ rows sourced from +data/ux_apps.json+ (UX / design demos).
class UxAppListing
  Votes = Struct.new(:count)

  DemoComment = Struct.new(:author_name, :author_handle, :body, :time_label, :rating, keyword_init: true)

  attr_reader :raw

  def initialize(raw)
    @raw = raw.stringify_keys
  end

  # Views use this to skip voting and other DB-only flows.
  def ux_demo? = true

  def awaiting_payment? = false
  def viewer_sees_archive? = false

  def id = raw["id"]
  def name = raw["name"].to_s
  def slug = raw["slug"].to_s
  def url = raw["url"].to_s
  def tagline = raw["tagline"].to_s
  def description = raw["description"].to_s
  def kind = raw["kind"].presence || "app"
  def format_category = raw["format_category"].to_s
  def tier = raw["tier"].presence || "free"
  def stack_build = raw["stack_build"].presence || "not_specified"

  def stack_build_other = raw["stack_build_other"].to_s.presence

  def stack_ai_other? = stack_build.to_s == "ai_other"

  def ai_assisted? = ActiveModel::Type::Boolean.new.cast(raw["ai_assisted"])

  def ai_disclosure_note = raw["ai_disclosure_note"].to_s.presence

  def promoted? = ActiveModel::Type::Boolean.new.cast(raw["promoted"])

  def votes
    Votes.new(raw["votes_count"].to_i)
  end

  def vibe_check_status = nil

  # Synthetic window so the live sidebar copy matches real listings.
  def expires_at = @expires_at ||= 30.days.from_now

  def to_param = slug

  def icon_url
    raw["icon_url"].presence || default_icon_url
  end

  def gallery_urls
    g = raw["gallery"]
    return g if g.is_a?(Array) && g.any?

    s = CGI.escape(slug)
    [
      "https://picsum.photos/seed/#{s}_g1/960/600",
      "https://picsum.photos/seed/#{s}_g2/960/600",
      "https://picsum.photos/seed/#{s}_g3/960/600"
    ]
  end

  def comments_count
    c = raw["comments_count"]
    return c.to_i if c.present?

    threads = raw["comments"]
    return threads.size if threads.is_a?(Array)

    7 + (slug.each_char.sum(&:ord) % 89)
  end

  def demo_comments
    threads = raw["comments"]
    if threads.is_a?(Array) && threads.any?
      threads.map { |h| demo_comment_from_hash(h.stringify_keys) }
    else
      self.class.synthetic_demo_comments(name)
    end
  end

  class << self
    def synthetic_demo_comments(product_name)
      [
        DemoComment.new(
          author_name: "Riley Park",
          author_handle: "rileyp",
          body: "Tried this yesterday—#{product_name} nails the onboarding. No config wall.",
          time_label: "3h ago",
          rating: 5
        ),
        DemoComment.new(
          author_name: "Morgan Ellis",
          author_handle: "morganbuilds",
          body: "Would love a team plan. Still bookmarking for launch day.",
          time_label: "1d ago",
          rating: 4
        ),
        DemoComment.new(
          author_name: "Devon Shah",
          author_handle: "devonshah",
          body: "Clean UI. Shipping something in the same space and this sets a high bar.",
          time_label: "2d ago",
          rating: nil
        )
      ]
    end
  end

  private

  def default_icon_url
    q = CGI.escape(name)
    "https://ui-avatars.com/api/?background=bd93f9&color=f8f8f2&name=#{q}&size=128&bold=true"
  end

  def demo_comment_from_hash(h)
    r = h["rating"].presence&.to_i
    r = nil unless r&.between?(1, 5)

    DemoComment.new(
      author_name: h["author_name"].presence || "Maker",
      author_handle: h["author_handle"].presence || "maker",
      body: h["body"].to_s,
      time_label: h["time_label"].presence || "recently",
      rating: r
    )
  end
end
