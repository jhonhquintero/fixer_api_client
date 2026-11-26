# frozen_string_literal: true

require_relative 'lib/fixer_api_client/version'

Gem::Specification.new do |spec|
  spec.name          = 'fixer_api_client'
  spec.version       = FixerApiClient::VERSION
  spec.authors       = ['Jhon Quintero']
  spec.email         = ['jhon@notgmail.co']

  spec.summary       = 'Another api client'
  spec.homepage      = 'https://github.com/jhonhquintero/fixer_api_client'
  spec.license       = 'MIT'
  spec.required_ruby_version = Gem::Requirement.new('>= 3.0.0')

  spec.description = <<~DESCRIPTION
    A Ruby client for the Fixer API providing currency conversion,
    mixed-currency arithmetic, BigDecimal precision, and thread-safe
    in-memory exchange-rate caching.
  DESCRIPTION

  # spec.metadata['allowed_push_host'] = 'TODO: Set to 'http://mygemserver.com''

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = 'https://github.com/jhonhquintero/fixer_api_client'
  spec.metadata['changelog_uri'] = 'https://github.com/jhonhquintero/fixer_api_client'

  # Specify which files should be added to the gem when it is released.
  # The `git ls-files -z` loads the files in the RubyGem that have been added into git.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      f.match?(%r{^(test|spec|features)/})
    end
  end

  spec.bindir        = 'exe'
  spec.executables   = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  spec.add_dependency 'bigdecimal'
  spec.add_dependency 'faraday'

  spec.add_development_dependency 'byebug'
  spec.add_development_dependency 'irb'
  spec.add_development_dependency 'rake', '~> 12'
  spec.add_development_dependency 'rspec', '~> 3'
end
