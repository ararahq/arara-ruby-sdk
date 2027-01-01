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
