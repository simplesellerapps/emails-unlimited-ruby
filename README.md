# Emailing Unlimited for Ruby

Sync contacts from a Ruby server or a Rails background job. Requires Ruby 3.3 or later.

## Install

Add this line to your Gemfile and run bundle install.

```ruby
gem "emails_unlimited", git: "https://github.com/simplesellerapps/emails-unlimited-ruby.git", tag: "v0.2.0"
```

For a Ruby script, download `emails_unlimited-0.2.0.gem` from the [GitHub release](https://github.com/simplesellerapps/emails-unlimited-ruby/releases/tag/v0.2.0) and run `gem install --local ./emails_unlimited-0.2.0.gem`.

## Sync one contact

In **Developers → API Keys**, have a workspace owner or admin create a **Secret Key**. Start with a sandbox key (`sk_test_`). Store it as `PLATFORM_API_KEY` in your server environment. Keep it out of source control, logs and browser code. Writes require `contacts:write`. Reads require `contacts:read`.

```ruby
require "emails_unlimited"

client = EmailsUnlimited::Client.new
contact = client.contacts.upsert(
  email: "robin@example.org",
  first_name: "Robin",
  tags: ["trial"],
  properties: {
    plan: "premium", loyalty_points: 150,
    is_vip: true, renewal_date: "2027-12-01"
  }
)
puts contact.fetch("id")
```

Find the address in **All Contacts** in the same workspace. Running the example again updates the same profile by normalized email. This call does not send email.

- Omit `email_consent_status` for a routine profile sync. New contacts start as `never_subscribed`. Existing contacts retain their consent. Only pass `"subscribed"` with a verified opt-in. Other accepted values are `"never_subscribed"`, `"pending"` and `"unsubscribed"`.
- Check the returned `"email_consent_status"`, `"suppressed"` and `"sendable"` fields. An upsert cannot override an existing opt-out or lift a suppression.
- You can also pass `last_name`, `country` and `signup_source`. A nonempty `tags` array replaces the current tags. An omitted or empty array keeps them.

The default origin is `https://emailingunlimited.com`. For another deployment, set `PLATFORM_API_BASE_URL` to its HTTPS origin without `/v1`. You can also pass `api_key:` and `base_url:` to the constructor. Plain HTTP is limited to loopback development.

## Custom fields

Pass a `properties` object on any single contact or batch row. Use the field key directly. The first example creates four fields in a new workspace. You can see their names and types in **Audience → Tags, Topics & Fields**.

Start with the client above and run this update. It changes the points balance, clears the renewal date and prints the unchanged plan. A JSON `null` clears just that contact's value. Omitted fields stay unchanged. An array or object replaces the whole value at that key.

```ruby
updated = client.contacts.upsert(
  email: "robin@example.org",
  properties: { loyalty_points: 175, renewal_date: nil }
)
puts updated.fetch("properties").fetch("plan")
```

| First value | Inferred field type |
| --- | --- |
| `"premium"` | Text |
| `150` | Number |
| `true` | Boolean |
| `"2027-12-01"` | Date |
| `"2027-12-01T10:00:00Z"` | Datetime in UTC |
| `["art", "music"]` | Text list |
| `{"level": 3}` | JSON object |

Use lowercase keys starting with a letter, with only letters, numbers and underscores (up to 64 characters). System fields and internal keys are reserved. Send numbers and booleans as JSON values. Quoted numbers create text fields. A new key with only a null value creates no field. Read values from `properties` on upsert and list responses.

Existing fields keep their type. A value the API cannot convert returns HTTP 422 with `field_type_mismatch`. Owners and admins can turn off automatic creation under **Audience → Tags, Topics & Fields**. In that mode, undeclared keys return `unknown_field`. A workspace supports 500 fields and each contact supports 64 KiB of custom values. A rejected row saves no changes.

Use a server that supports contact properties. If the response omits them after a write, the SDK reports an error. Check the contact before retrying because an older server may have saved the standard fields.

## Sync several contacts

```ruby
results = client.contacts.upsert_many([
  { email: "robin@example.org", country: "CA", idempotency_key: "signup-104" },
  { email: "kai@example.org", first_name: "Kai", idempotency_key: "signup-105" }
])
```

Use this for small collections. Each row makes one request, in order. The method returns an array on success and stops at the first error. Earlier writes stay saved. For a large import, use **Audience → Imports**.

Use a unique key per change, such as a persisted job ID plus a row ID. Reuse that key only with the same payload. To resume after an uncertain result, replay the same rows with the same keys within 24 hours. Use a fresh key for a corrected row.

## Find contacts

```ruby
page = client.contacts.list(q: "robin", page: 1, limit: 25)
client.contacts.each(tag: "trial", filter: "sendable") do |person|
  puts person.fetch("id")
end
```

`list` fetches one page. `each` requests pages as needed. Both accept `q`, `tag`, `filter`, `page` and `limit` (1–250). The results are newest first, so concurrent writes may move records between pages.

The dashboard's Ruby tab uses the same client. For any operation in the API catalogue, pass its name and a hash to `client.call`, for example `client.call("contacts.list", { tag: "trial" })`. Results are the response's `data` value with string keys.

## Handle failures

```ruby
begin
  client.contacts.upsert(email: "robin@example.org", idempotency_key: "profile-change-106")
rescue EmailsUnlimited::APIError => error
  warn "Request failed (HTTP #{error.status}, #{error.code})"
rescue EmailsUnlimited::ConnectionError, EmailsUnlimited::InvalidResponseError => error
  warn "Check the result before retrying (#{error.class})"
end
```

The client generates an idempotency key for writes unless you supply one. It retries connection failures, HTTP 429 and 5xx up to twice, keeping the same key and body. It honors `Retry-After` and returns control to your job for long delays. Use `error.idempotency_key` to recover an uncertain write. An `APIError` also exposes `status`, `code`, `detail` and `retry_after`. Treat error details as potentially containing contact data. Check the key and workspace for 401 or 403, the original payload for 409 and the contact fields for 422.
