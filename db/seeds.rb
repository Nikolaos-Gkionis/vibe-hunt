# Demo accounts for local UX checks (change passwords in production).
founder = User.find_or_initialize_by(email_address: "founder@vibehunt.dev")
if founder.new_record?
  founder.password = "password"
  founder.password_confirmation = "password"
end
founder.display_name = "Alex Rivera"
founder.title = "Builder · Vibe Hunt"
founder.save!

demo = User.find_or_initialize_by(email_address: "demo@vibehunt.dev")
if demo.new_record?
  demo.password = "password"
  demo.password_confirmation = "password"
end
demo.display_name = "Jamie Chen"
demo.title = "Founder at Northwind Labs"
demo.save!

listing = demo.listings.find_or_initialize_by(slug: "aurora-palette")
if listing.new_record?
  listing.assign_attributes(
    name: "Aurora Palette",
    url: "https://example.com/aurora",
    tagline: "Command palette for every app you use.",
    description: "A seeded listing so you can test signed-in upvotes, comments, and the product page without going through checkout.",
    format_category: :web_online,
    tier: :pro,
    kind: :app,
    stack_build: :cursor,
    ai_assisted: true,
    ai_disclosure_note: "Command suggestions use a small on-device model; cloud features are opt-in."
  )
end
listing.state = :live
listing.published_at ||= Time.current
listing.expires_at ||= 30.days.from_now
listing.save!

Vote.find_or_create_by!(user: founder, listing: listing)
Comment.find_or_create_by!(user: founder, listing: listing, body: "Super clean motion on the spotlight transition—nice work!")

showcase = founder.listings.find_or_initialize_by(slug: "vibe-hunt-showcase")
if showcase.new_record?
  showcase.assign_attributes(
    name: "Vibe Hunt Showcase",
    url: "https://example.com/vibe-hunt",
    tagline: "See how the signed-in feed looks with comments and vibes.",
    description: "A second seeded listing owned by Alex so Jamie can test an upvoted row on the home feed.",
    format_category: :pwa,
    tier: :free,
    kind: :app,
    stack_build: :not_specified,
    ai_assisted: false
  )
end
showcase.state = :live
showcase.published_at ||= Time.current
showcase.expires_at ||= 7.days.from_now
showcase.save!

Vote.find_or_create_by!(user: demo, listing: showcase)
