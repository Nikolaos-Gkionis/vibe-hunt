require "base64"
require "openssl"

module Polar
  module StandardWebhooks
    SECRET_PREFIX = "whsec_"

    module_function

    def secret
      ENV["POLAR_WEBHOOK_SECRET"].presence
    end

    def verified?(raw_post, headers)
      sec = secret
      return true if sec.blank?

      webhook_id = headers["webhook-id"]
      webhook_timestamp = headers["webhook-timestamp"]
      signature_header = headers["webhook-signature"]
      return false if webhook_id.blank? || webhook_timestamp.blank? || signature_header.blank?

      signed_content = "#{webhook_id}.#{webhook_timestamp}.#{raw_post}"
      secret_key = decode_secret(sec)
      expected_sig = OpenSSL::HMAC.digest(OpenSSL::Digest.new("sha256"), secret_key, signed_content)

      signature_header.split.each do |part|
        version, encoded = part.split(",", 2)
        next unless version == "v1" && encoded

        candidate = Base64.strict_decode64(encoded)
        return true if ActiveSupport::SecurityUtils.secure_compare(candidate, expected_sig)
      rescue ArgumentError
        next
      end

      false
    end

    def decode_secret(secret)
      raw = secret.delete_prefix(SECRET_PREFIX)
      Base64.strict_decode64(raw)
    end
  end
end
