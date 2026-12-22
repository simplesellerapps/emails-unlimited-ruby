# frozen_string_literal: true

require_relative "lib/emails_unlimited/version"

Gem::Specification.new do |spec|
  spec.name = "emails_unlimited"
  spec.version = EmailsUnlimited::VERSION
  spec.authors = ["Emailing Unlimited"]
  spec.email = ["hello@emailingunlimited.com"]
  spec.homepage = "https://emailingunlimited.com"
  spec.summary = "Sync contacts and call the Emailing Unlimited REST API from Ruby."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.3"
  spec.files = %w[LICENSE README.md emails_unlimited.gemspec examples/upsert.rb] +
    Dir.glob("lib/**/*.rb", base: __dir__)
end
