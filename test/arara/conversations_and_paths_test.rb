require "test_helper"

class ConversationReplyTest < Minitest::Test
  include ClientTestHelpers

  def test_should_reply_with_media
    with_client([FakeResponse.new(200, {})]) do |client, transport|
      client.conversations.reply(conversation_id: "c1", media_url: "https://example.com/a.png")
      assert_equal(
        { "conversationId" => "c1", "mediaUrl" => "https://example.com/a.png" },
        json_body(transport.requests.first)
      )
    end
  end
end

class PathEscapingTest < Minitest::Test
  include ClientTestHelpers

  def test_should_keep_identifiers_inside_their_path_segment
    responses = Array.new(3) { FakeResponse.new(200, {}) }
    with_client(responses) do |client, transport|
      client.contacts.get("+55 00")
      client.messages.get("a/b?c")
      client.templates.delete("../x")

      assert_equal(
        ["/v1/contacts/%2B55%2000", "/v1/messages/a%2Fb%3Fc", "/v1/templates/..%2Fx"],
        transport.requests.map(&:path)
      )
    end
  end
end
