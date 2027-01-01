# AraraHQ Ruby SDK

Official Ruby SDK for the [AraraHQ](https://ararahq.com) API.

AraraHQ: WhatsApp for Brazilian companies. Team inbox with AI, campaigns and systems connected through the API.

Zero runtime dependencies: pure Ruby stdlib (`net/http`, `json`, `uri`, `time`, `securerandom`). Ruby >= 3.0.

## Install

```ruby
gem "ararahq"
```

```bash
gem install ararahq
```

## Usage

```ruby
require "arara"

client = Arara::Client.new(api_key: "ara_live_...")

# Send a template message. `deliver` is an alias of `send_message`.
result = client.messages.send_message(
  receiver: "5511999998888",          # also accepts "+55..." and "whatsapp:+55..."
  sender: "+5511888887777",           # optional: which of your numbers sends it
  template_name: "boas_vindas",
  template_variables: ["Micael"],
  idempotency_key: "order-1234"       # optional: generated when omitted
)
puts result["id"]

client.messages.get(result["id"])

# Up to 1000 receivers of the same template
client.messages.send_batch(
  template_name: "boas_vindas",
  messages: [{ "receiver" => "5511999998888", "variables" => ["Ana"] }]
)

# Paginated lists return Arara::Page (Enumerable over `data`)
page = client.templates.list(status: "APPROVED", page: 0, size: 50)
page.each { |template| puts template["id"] }
page.pagination.total_pages
page.next_page?

# Templates are addressed by id (UUID)
client.templates.get_status(page.data.first["id"])
client.templates.find_by_name("boas_vindas") # local filter over list

# Campaigns (idempotency key is auto-generated when omitted)
client.campaigns.create(
  {
    "name" => "Reativação Julho",
    "templateName" => "reativacao",
    "contacts" => [{ "to" => "5511999998888", "variables" => ["Micael"] }]
  }
)
```

```ruby
# SMS and e-mail
client.messages.send_message(receiver: "+5511999998888", channel: "sms", body: "Your code is 1234")
client.messages.send_message(receiver: "someone@example.com", channel: "email", subject: "Hello", body: "Hi")
```

Responses are parsed from JSON into plain Ruby `Hash` objects with string keys, exactly as the API returns them.

## Configuration

```ruby
Arara::Client.new(
  api_key: "ara_live_...",
  base_url: "https://api.ararahq.com", # default
  timeout: 10,                          # seconds, default
  max_retries: 3                        # default
)
```

`GET`, `PUT` and `DELETE`, and any request carrying an `Idempotency-Key`, are retried on `429`, `5xx` and network errors with exponential backoff, honoring `Retry-After`. A `POST`/`PATCH` without `Idempotency-Key` is never retried. A `Retry-After` above 30 seconds, `MARKETING_FREQUENCY_EXCEEDED` and `MESSAGING_LIMIT_REACHED` are raised at once. `messages.send_message`, `messages.send_batch` and `campaigns.create` always send one (a UUID v4 when you do not pass yours), reused across retries, so a retry never duplicates a send.

## Resources

`auth`, `messages`, `templates`, `contacts`, `conversations`, `wallet`, `numbers`, `smart_links`, `campaigns`, `opt_outs`.

## API key permissions

A `READ` key can read messages, campaigns, templates, numbers, contacts, conversations and wallet transactions. Writes need the matching permission (`MESSAGES_SEND`, `CAMPAIGNS_SEND`, `TEMPLATES_WRITE`, `CONTACTS_WRITE`). `auth.me`, conversation writes, number writes, reading auto-recharge, smart links and `opt_outs` require an `ADMIN` key. Permissions are enforced by the API. Only a signed-in person can change auto-recharge: the API refuses this write to API keys (`403 DASHBOARD_ONLY`). Change it in the dashboard.

## Webhooks

Verify each delivery before parsing it, with the secret shown in the dashboard:

```ruby
valid = Arara::Webhooks.verify(
  secret: ENV.fetch("ARARA_WEBHOOK_SECRET"),
  timestamp: request.get_header("HTTP_X_ARARA_TIMESTAMP"),
  signature: request.get_header("HTTP_X_ARARA_SIGNATURE"),
  body: request.body.read
)
head :unauthorized unless valid
```

Deliveries can repeat and arrive out of order; deduplicate on `X-Arara-Delivery-Id`.

## Errors

Every failed request raises an `Arara::Error` (or a subclass) with `status_code`, `code`, `message`, `details` and `retry_after`.

| Status | Class |
|---|---|
| 400 | `Arara::BadRequestError` |
| 401, 403 without `code` (invalid key or missing permission) | `Arara::AuthenticationError` |
| 402 | `Arara::PaymentRequiredError` |
| 403 `PLAN_FEATURE_LOCKED` | `Arara::PlanFeatureLockedError` (`feature`, `current_plan`, `upgrade_to`) |
| 403 with another `code` | `Arara::PermissionError` |
| 404 | `Arara::NotFoundError` |
| 409 | `Arara::ConflictError` |
| 422 | `Arara::UnprocessableEntityError` (e.g. `INVALID_RECIPIENT`, `TEMPLATE_PAUSED`, unknown phone on `contacts.get`) |
| 429 | `Arara::RateLimitError` |
| 5xx | `Arara::ServerError` |
| network | `Arara::NetworkError` |

```ruby
begin
  client.messages.send_message(receiver: "5511999998888", template_name: "x")
rescue Arara::PlanFeatureLockedError => e
  puts "upgrade to #{e.upgrade_to}"
rescue Arara::RateLimitError => e
  puts "retry after #{e.retry_after}s"
rescue Arara::Error => e
  puts "#{e.code}: #{e.message}"
end
```

## Development

```bash
bundle install
bundle exec rake test
```

## License

MIT. See [LICENSE](LICENSE).
