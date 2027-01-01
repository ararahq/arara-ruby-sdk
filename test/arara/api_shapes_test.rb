require "test_helper"

class ErrorShapesTest < Minitest::Test
  include ClientTestHelpers

  def error_for(status, body)
    with_client([FakeResponse.new(status, body)]) do |client, _|
      return assert_raises(Arara::Error) { client.messages.get("m1") }
    end
  end

  def test_should_keep_the_text_of_string_errors
    error = error_for(400, { "error" => "Conversation window closed" })
    assert_equal "Conversation window closed", error.message
    assert_nil error.code
  end

  def test_should_read_code_and_message_strings
    error = error_for(400, { "error" => "configure_webhook_first", "message" => "Configure it" })
    assert_equal ["configure_webhook_first", "Configure it"], [error.code, error.message]
    assert_equal "invalid_id", error_for(400, { "error" => "invalid_id" }).code
  end

  def test_should_treat_auth_filter_body_as_codeless
    body = { "timestamp" => "2026-01-01T00:00:00+00:00", "status" => 403, "error" => "Forbidden", "path" => "/v1/x" }
    error = error_for(403, body)
    assert_instance_of Arara::AuthenticationError, error
    assert_nil error.code
  end
end
