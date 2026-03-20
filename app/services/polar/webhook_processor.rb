module Polar
  class WebhookProcessor
    def self.call(raw_body)
      new(JSON.parse(raw_body)).call
    end

    def initialize(payload)
      @payload = payload
    end

    def call
      event_id = @payload["id"].to_s
      return :ignored if event_id.blank?

      listing_id = deep_find_listing_id(@payload)
      listing = Listing.find_by(id: listing_id)
      return :ignored unless listing

      return :duplicate if listing.polar_event_id == event_id

      return :ignored unless payment_like_event?
      return :ignored unless listing.awaiting_payment?

      listing.publish_after_payment!(polar_order_id: order_reference&.to_s.presence, polar_event_id: event_id)
      :processed
    end

    private

    def payment_like_event?
      type = @payload["type"].to_s
      type.match?(/order\.(paid|updated)|checkout\.(confirmed|succeeded)|payment\.(succeeded|completed)/i)
    end

    def order_reference
      data = @payload["data"]
      return nil unless data.is_a?(Hash)

      data["order_id"] || data.dig("order", "id") || data["id"]
    end

    def deep_find_listing_id(obj, depth = 0)
      return nil if depth > 10

      case obj
      when Hash
        %w[listing_id client_reference_id].each do |key|
          val = obj[key]
          next if val.blank?

          return val.to_i if val.to_s.match?(/\A\d+\z/)
        end
        obj.each_value { |v| id = deep_find_listing_id(v, depth + 1); return id if id }
      when Array
        obj.each { |v| id = deep_find_listing_id(v, depth + 1); return id if id }
      end
      nil
    end
  end
end
