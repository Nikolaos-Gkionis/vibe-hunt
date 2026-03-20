# Blends live listings for the home (and category) feed so paid tiers cannot
# crowd out free launches when many people pay for Pro / Partner at once.
#
# Without mixing, a straight `ORDER BY published_at` is already fair: everyone
# competes on time. If we *boost* paid rows (or add a future "featured" flag),
# we need caps + interleaving so organic listings still surface.
#
# Rules (first page):
# - Take a wider pool from the DB, partition into paid (pro/partner) vs free.
# - Emit up to ORGANIC_STREAK free rows, then at most one paid row, repeat.
# - Never more than MAX_PAID_IN_PAGE paid rows on that page (when building up to +limit+).
module HomeFeed
  module_function

  ORGANIC_STREAK = 5
  MAX_PAID_IN_PAGE = 8
  POOL_LIMIT = 120

  def mix(entries, limit: 50)
    arr = entries.to_a
    return arr.first(limit) if arr.empty?

    paid, organic = arr.partition { |e| paid_feed_boost?(e) }
    return arr.first(limit) if paid.empty?

    paid.sort_by! { |l| -timestamp(l) }
    organic.sort_by! { |l| -timestamp(l) }

    # Nothing to interleave — fall back to pure recency.
    return paid.first(limit) if organic.empty?

    out = []
    pi = oi = 0
    paid_used = 0

    while out.length < limit && (oi < organic.length || pi < paid.length)
      ORGANIC_STREAK.times do
        break if out.length >= limit
        break if oi >= organic.length

        out << organic[oi]
        oi += 1
      end
      break if out.length >= limit

      if paid_used < MAX_PAID_IN_PAGE && pi < paid.length
        out << paid[pi]
        pi += 1
        paid_used += 1
      elsif oi < organic.length
        out << organic[oi]
        oi += 1
      else
        break
      end
    end

    out
  end

  def paid_feed_boost?(listing)
    listing.is_a?(Listing) && !listing.free?
  end

  def timestamp(listing)
    t = listing.try(:published_at) || listing.try(:created_at)
    t&.to_f || 0.0
  end
end
