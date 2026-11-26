# frozen_string_literal: true

require 'faraday'

module FixerApiClient
  # Handles the connection to the Fixer.io API.
  class Connection
    def self.connection
      ::Faraday.new(url: url) do |conn|
        conn.adapter :net_http
      end
    end

    def self.url
      ENV['FIXER_IO_API_URL'] || 'https://data.fixer.io/api'
    end
  end
end
