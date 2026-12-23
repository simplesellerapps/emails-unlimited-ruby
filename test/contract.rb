require "emails_unlimited"

client = EmailsUnlimited::Client.new(api_key: "sk_test_example", base_url: "http://127.0.0.1:18444")
rows = client.contacts.upsert_many([
  { email: "retry@example.org", idempotency_key: "job-1",
    properties: { plan: nil, is_vip: false, interests: %w[art music], profile: { count: 0 } } },
  { email: "second@example.org" }
])
raise unless rows.map { |r| r["id"] } == %w[ct_retry ct_second]
raise unless rows.first.fetch("properties").fetch("is_vip") == false
raise unless client.contacts.each(tag: "trial & vip", limit: 1).map { |r| r["id"] } == ["ct_1"]
raise unless client.call("campaigns.get", { id: "cmp_42" })["id"] == "cmp_42"
begin
  client.contacts.upsert(email: "invalid")
  raise "Expected a validation error"
rescue EmailsUnlimited::APIError => e
  raise unless e.status == 422 && e.code == "validation_failed" && e.idempotency_key
end

begin
  client.contacts.upsert(email: "legacy@example.org", properties: { plan: "trial" })
  raise "Missing properties must not look like success"
rescue EmailsUnlimited::InvalidResponseError => e
  raise unless e.idempotency_key
end
