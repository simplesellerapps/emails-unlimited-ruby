# frozen_string_literal: true

module EmailsUnlimited
  class Contacts
    def initialize(client)
      @client = client
    end

    def upsert(email:, first_name: nil, last_name: nil, country: nil, tags: nil,
               signup_source: nil, email_consent_status: nil, properties: nil, idempotency_key: nil)
      fields = { email:, first_name:, last_name:, country:, tags:, signup_source:, email_consent_status:, properties: }
      @client.call("contacts.create", fields.compact, idempotency_key:)
    end

    # The API commits each address separately. Stop on the first rejected row.
    def upsert_many(rows)
      rows.map { |row| upsert(**row.transform_keys(&:to_sym)) }
    end

    def list(page: 1, limit: 50, filter: nil, tag: nil, q: nil)
      unless page.is_a?(Integer) && (1..1_000_000).cover?(page) && limit.is_a?(Integer) && (1..250).cover?(limit)
        raise ArgumentError, "page must be 1–1000000 and limit must be 1–250"
      end

      @client.call("contacts.list", { page:, limit:, filter:, tag:, q: }.compact)
    end

    def each(page: 1, limit: 50, **filters)
      return enum_for(:each, page:, limit:, **filters) unless block_given?

      loop do
        rows = list(page:, limit:, **filters)
        rows.each { |row| yield row }
        break if rows.size < limit

        page += 1
      end
    end
  end
end
