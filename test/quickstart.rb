# Run the packaged example against a loopback-only HTTP fixture in Buildkite.
require "json"
require "socket"
require "timeout"

server = TCPServer.new("127.0.0.1", 0)
ENV["PLATFORM_API_BASE_URL"] = "http://127.0.0.1:#{server.addr[1]}"
ENV["PLATFORM_API_KEY"] = "sk_test_example"

Timeout.timeout(15) do
  receiver = Thread.new do
    socket = server.accept
    begin
      request_line = socket.gets
      headers = {}
      while (line = socket.gets) && line != "\r\n"
        name, value = line.split(":", 2)
        headers[name.downcase] = value.strip
      end
      body = JSON.parse(socket.read(Integer(headers.fetch("content-length"))))
      response = JSON.generate(ok: true, operation: "contacts.create",
                               data: { id: "ct_demo", sendable: false, properties: body["properties"] })
      socket.write("HTTP/1.1 201 Created\r\nContent-Type: application/json\r\nContent-Length: #{response.bytesize}\r\nConnection: close\r\n\r\n#{response}")
      [request_line, headers, body]
    ensure
      socket.close
    end
  end

  gem_dir = Gem::Specification.find_by_name("emails_unlimited").full_gem_path
  load File.join(gem_dir, "examples/upsert.rb")
  request_line, headers, contact = receiver.value
  raise "Unexpected endpoint" unless request_line == "POST /v1/contacts HTTP/1.1\r\n"
  raise "Missing bearer token" unless headers["authorization"] == "Bearer sk_test_example"
  raise "Missing write key" if headers["idempotency-key"].to_s.empty?
  raise "Missing API version" unless headers["api-version"] == EmailsUnlimited::API_VERSION
  raise "Wrong request body" unless contact["email"] == "robin@example.org" && !contact.key?("email_consent_status")
  raise "Missing custom fields" unless contact.dig("properties", "loyalty_points") == 150
end

puts "Ruby #{RUBY_VERSION} installed gem quickstart passed"
