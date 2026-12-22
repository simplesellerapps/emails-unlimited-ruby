require "emails_unlimited"

client = EmailsUnlimited::Client.new
contact = client.contacts.upsert(
  email: "robin@example.org",
  first_name: "Robin",
  tags: ["trial"]
)
puts contact.fetch("id")
