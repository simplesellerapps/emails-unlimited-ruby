# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require "securerandom"
require "time"
require "uri"

module EmailsUnlimited
  class Client
    DEFAULT_ORIGIN = "https://emailingunlimited.com"
    MAX_RETRIES = 2
    MAX_RETRY_DELAY = 30

    attr_reader :contacts

    def initialize(api_key: ENV["PLATFORM_API_KEY"], base_url: ENV.fetch("PLATFORM_API_BASE_URL", DEFAULT_ORIGIN))
      @api_key = header_value(api_key, "api_key")
      @origin = parse_origin(base_url)
      @contacts = Contacts.new(self)
    end

    def inspect
      "#<#{self.class} base_url=#{@origin}>"
    end

    def call(operation, input = {}, idempotency_key: nil)
      verb, path = ROUTES.fetch(operation) { raise ArgumentError, "Unknown API operation" }
      fields = input.transform_keys(&:to_s)
      path = path.gsub(/\{(\w+)\}/) do
        name = Regexp.last_match(1)
        id = fields.delete(name).to_s
        raise ArgumentError, "Invalid or missing #{name}" unless id.match?(/\A[a-zA-Z0-9_-]+\z/)

        id
      end

      case verb
      when "GET"
        query = URI.encode_www_form(fields.compact)
        request = Net::HTTP::Get.new(query.empty? ? path : "#{path}?#{query}")
      when "POST"
        request = Net::HTTP::Post.new(path)
        request["Idempotency-Key"] = idempotency_key.nil? ? SecureRandom.uuid : header_value(idempotency_key, "idempotency_key")
        request["Content-Type"] = "application/json"
        request.body = JSON.generate(fields)
      else
        raise ArgumentError, "Unsupported HTTP method #{verb}"
      end

      request["Authorization"] = "Bearer #{@api_key}"
      request["Api-Version"] = API_VERSION
      request["User-Agent"] = "platform-ruby/#{VERSION} (#{RUBY_ENGINE} #{RUBY_VERSION})"
      request["Accept"] = "application/json, application/problem+json"
      result = execute(request, operation)
      if operation == "contacts.create" && fields.key?("properties") &&
         !(result.is_a?(Hash) && result["properties"].is_a?(Hash))
        raise InvalidResponseError.new("Server did not return contact properties", idempotency_key: request["Idempotency-Key"])
      end
      result
    end

    private

    def header_value(value, name)
      unless value.is_a?(String) && value.match?(/\A[!-~]+\z/)
        raise ArgumentError, "Supply a nonempty #{name} without spaces or control characters"
      end

      value.dup.freeze
    end

    def parse_origin(url)
      uri = URI.parse(url.to_s)
      local = uri.scheme == "http" && %w[localhost 127.0.0.1 ::1].include?(uri.hostname)
      return uri if (uri.scheme == "https" || local) && uri.host && ["", "/"].include?(uri.path) &&
                    !uri.userinfo && !uri.query && !uri.fragment

      raise ArgumentError, "base_url must be an HTTPS origin or a loopback HTTP origin"
    rescue URI::InvalidURIError
      raise ArgumentError, "Invalid base_url"
    end

    def execute(request, operation)
      key = request["Idempotency-Key"]
      retries = 0
      begin
        http = Net::HTTP.new(@origin.hostname, @origin.port)
        http.use_ssl = @origin.scheme == "https"
        http.open_timeout = 5
        http.read_timeout = http.write_timeout = 30
        http.max_retries = 0
        decode(http.request(request), operation, key)
      rescue APIError => error
        raise unless error.status == 429 || (500..599).cover?(error.status)
        raise if retries >= MAX_RETRIES || error.retry_after.to_i > MAX_RETRY_DELAY

        sleep(error.retry_after || 0.5 * (2**retries))
        retries += 1
        retry
      rescue Timeout::Error, SocketError, SystemCallError, IOError, Net::HTTPBadResponse => error
        if retries >= MAX_RETRIES
          raise ConnectionError.new("Request failed (#{error.class})", idempotency_key: key)
        end

        sleep(0.5 * (2**retries))
        retries += 1
        retry
      rescue OpenSSL::SSL::SSLError
        raise ConnectionError.new("TLS connection failed", idempotency_key: key)
      end
    end

    def decode(response, operation, key)
      status = response.code.to_i
      payload = begin
        JSON.parse(response.body.to_s)
      rescue JSON::ParserError
        nil
      end

      unless (200..299).cover?(status)
        problem = payload.is_a?(Hash) ? payload : {}
        raise APIError.new(status:, problem:, retry_after: retry_delay(response["Retry-After"]), idempotency_key: key)
      end

      unless payload.is_a?(Hash) && payload["ok"] == true && payload["operation"] == operation &&
             payload.key?("data") && (operation != "contacts.list" || payload["data"].is_a?(Array))
        raise InvalidResponseError.new("Unexpected response for #{operation}", idempotency_key: key)
      end

      payload["data"]
    end

    def retry_delay(value)
      return if value.nil?
      return value.to_i if value.match?(/\A\d+\z/)

      [(Time.httpdate(value) - Time.now).ceil, 0].max
    rescue ArgumentError
      nil
    end
  end
end
