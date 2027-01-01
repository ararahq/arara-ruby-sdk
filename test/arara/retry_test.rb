require "test_helper"

class RetryLimitsTest < Minitest::Test
  include ClientTestHelpers

  def limited(code, headers = {})
    FakeResponse.new(429, { "error" => { "code" => code, "message" => "x", "details" => {} } }, headers)
  end

  def assert_single_attempt(response)
    with_client([response, FakeResponse.new(202, {})]) do |client, transport|
      assert_raises(Arara::RateLimitError) { client.messages.send_message(receiver: "+5500000000000", body: "hi") }
      assert_equal 1, transport.requests.size
    end
  end

  def test_should_not_wait_longer_than_the_cap
    assert_single_attempt(limited("SEND_RATE_LIMITED", { "Retry-After" => "3600" }))
  end

  def test_should_not_retry_limits_that_clear_hours_later
    assert_single_attempt(limited("MARKETING_FREQUENCY_EXCEEDED"))
    assert_single_attempt(limited("MESSAGING_LIMIT_REACHED"))
  end
end

class TransportErrorsTest < Minitest::Test
  include ClientTestHelpers

  def test_should_wrap_dns_and_tls_failures
    [SocketError.new("getaddrinfo"), OpenSSL::SSL::SSLError.new("handshake")].each do |failure|
      with_client([failure], max_retries: 0) do |client, _|
        assert_raises(Arara::NetworkError) { client.messages.get("m1") }
      end
    end
  end
end
