require "test_helper"

class WebhooksTest < Minitest::Test
  SECRET = "whsec_test_0123456789abcdefghijklmnopqrstuvwxyzABCDE".freeze
  TIMESTAMP = "1767225600".freeze
  BODY = '{"event":"webhook.test","apiVersion":"2026-05-13","data":{"test":true},' \
         '"timestamp":"2026-01-01T00:00:00Z","organizationId":"00000000-0000-0000-0000-000000000001"}'.freeze
  SIGNATURE = "sha256=a3a88f2af4a4be4858ab9f1adde72cbbfd69bc5adfe10615eef32cb475dc5589".freeze

  def verify(now: Time.at(TIMESTAMP.to_i), **overrides)
    Arara::Webhooks.verify(
      **{ secret: SECRET, timestamp: TIMESTAMP, signature: SIGNATURE, body: BODY, now: now }.merge(overrides)
    )
  end

  def test_should_accept_the_reference_signature
    assert verify
  end

  def test_should_refuse_tampered_or_stale_deliveries
    refute verify(body: "#{BODY} ")
    refute verify(secret: "whsec_other")
    refute verify(secret: "")
    refute verify(secret: nil)
    refute verify(signature: nil)
    refute verify(signature: "sha256=00")
    refute verify(timestamp: "x")
    refute verify(timestamp: nil)
    refute verify(now: Time.at(TIMESTAMP.to_i + 301))
  end
end
