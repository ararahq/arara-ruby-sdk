require "test_helper"

class SendingTest < Minitest::Test
  include ClientTestHelpers

  def test_should_send_email_fields
    with_client([FakeResponse.new(202, {})]) do |client, transport|
      client.messages.send_message(
        receiver: "someone@example.com", channel: "email", subject: "s", html: "<p>x</p>",
        reply_to_email: "reply@example.com"
      )
      body = json_body(transport.requests.first)
      assert_equal %w[email s <p>x</p> reply@example.com], body.values_at("channel", "subject", "html", "replyToEmail")
    end
  end

  def test_should_send_batch_from_chosen_number
    with_client([FakeResponse.new(202, {}), FakeResponse.new(202, {})]) do |client, transport|
      client.messages.send_batch(template_name: "t", messages: [{ "receiver" => "1" }], sender: "+5500000000000")
      client.messages.send_batch(template_name: "t", messages: [{ "receiver" => "1" }])

      assert_equal "+5500000000000", json_body(transport.requests[0])["sender"]
      refute json_body(transport.requests[1]).key?("sender")
    end
  end
end
