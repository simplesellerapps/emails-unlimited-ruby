# frozen_string_literal: true

module EmailsUnlimited
  class Error < StandardError
    attr_reader :idempotency_key

    def initialize(message, idempotency_key:)
      @idempotency_key = idempotency_key
      super(message)
    end
  end

  class ConnectionError < Error; end
  class InvalidResponseError < Error; end

  class APIError < Error
    attr_reader :status, :code, :detail, :retry_after

    def initialize(status:, problem:, retry_after:, idempotency_key:)
      @status = status
      @code = problem["code"] || "http_error"
      @detail = problem["detail"]
      @retry_after = retry_after
      # The server may include contact data in the problem detail.
      super("Emailing Unlimited returned HTTP #{status} (#{code})", idempotency_key: idempotency_key)
    end
  end
end
