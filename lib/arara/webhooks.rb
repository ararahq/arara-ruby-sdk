require "openssl"

module Arara
  # Verification of the webhooks AraraHQ sends to your server.
  module Webhooks
    DEFAULT_TOLERANCE = 300

    module_function

    # True when the delivery was signed with your webhook secret (the whole "whsec_..." string) and is at most
    # +tolerance+ seconds old. +timestamp+ and +signature+ are the X-Arara-Timestamp and X-Arara-Signature
    # headers; +body+ is the raw request body, before parsing.
    def verify(secret:, timestamp:, signature:, body:, tolerance: DEFAULT_TOLERANCE, now: Time.now)
      return false if secret.to_s.empty? || signature.nil?

      seconds = Integer(timestamp.to_s, 10, exception: false)
      return false if seconds.nil? || (now.to_i - seconds).abs > tolerance

      message = "#{timestamp}.".b + body.to_s.b
      expected = "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', secret.to_s, message)}"
      expected.bytesize == signature.to_s.bytesize && OpenSSL.fixed_length_secure_compare(expected, signature.to_s)
    end
  end
end
