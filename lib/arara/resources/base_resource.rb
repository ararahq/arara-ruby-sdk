require "securerandom"
require "uri"

module Arara
  module Resources
    class BaseResource
      def initialize(http)
        @http = http
      end

      private

      # Percent-encodes one path segment, so an identifier can never change the route.
      def segment(value)
        URI.encode_www_form_component(value.to_s).gsub("+", "%20")
      end

      def idempotency_key_or_generate(key)
        normalized = key.to_s.strip
        normalized.empty? ? SecureRandom.uuid : normalized
      end
    end
  end
end
