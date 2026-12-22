# frozen_string_literal: true
# Generated from the public OpenAPI document by sdks/ruby/generate.rb.

module EmailsUnlimited
  API_VERSION = "2026-12-01"

  ROUTES = {
    "approvals.list" => ["GET", "/v1/approvals"].freeze,
    "billing.estimate" => ["POST", "/v1/billing/estimate"].freeze,
    "billing.overview" => ["GET", "/v1/billing/overview"].freeze,
    "campaigns.confirm_send" => ["POST", "/v1/campaigns/{id}/confirm_send"].freeze,
    "campaigns.create" => ["POST", "/v1/campaigns"].freeze,
    "campaigns.get" => ["GET", "/v1/campaigns/{id}"].freeze,
    "campaigns.list" => ["GET", "/v1/campaigns"].freeze,
    "campaigns.pause" => ["POST", "/v1/campaigns/{id}/pause"].freeze,
    "campaigns.prepare_send" => ["POST", "/v1/campaigns/{id}/prepare_send"].freeze,
    "contacts.create" => ["POST", "/v1/contacts"].freeze,
    "contacts.list" => ["GET", "/v1/contacts"].freeze,
    "contacts.suppress" => ["POST", "/v1/suppressions"].freeze,
    "domains.create" => ["POST", "/v1/domains"].freeze,
    "domains.list" => ["GET", "/v1/domains"].freeze,
    "flows.create" => ["POST", "/v1/flows"].freeze,
    "flows.list" => ["GET", "/v1/flows"].freeze,
    "flows.set_status" => ["POST", "/v1/flows/{id}/status"].freeze,
    "forms.list" => ["GET", "/v1/forms"].freeze,
    "lists.create" => ["POST", "/v1/lists"].freeze,
    "lists.list" => ["GET", "/v1/lists"].freeze,
    "messages.send" => ["POST", "/v1/messages"].freeze,
    "reports.campaign" => ["GET", "/v1/reports/campaigns/{id}"].freeze,
    "reports.overview" => ["GET", "/v1/reports/overview"].freeze,
    "segments.evaluate" => ["POST", "/v1/segments/evaluate"].freeze,
    "segments.generate" => ["POST", "/v1/segments/generate"].freeze,
    "segments.list" => ["GET", "/v1/segments"].freeze,
    "sentinel.status" => ["GET", "/v1/trust/sentinel"].freeze,
    "suppressions.list" => ["GET", "/v1/suppressions"].freeze,
    "templates.create" => ["POST", "/v1/templates"].freeze,
    "templates.list" => ["GET", "/v1/templates"].freeze,
    "webhooks.list" => ["GET", "/v1/webhooks"].freeze,
  }.freeze
end
