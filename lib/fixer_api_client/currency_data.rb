# frozen_string_literal: true

require 'bigdecimal'
require 'json'
require 'thread'

module FixerApiClient
  # Loads bundled symbols and caches exchange rates in memory per process.
  class CurrencyData
    CACHE_TTL = 86_400
    MAX_STALE_AGE = 7 * CACHE_TTL
    RETRY_DELAY = 60
    CACHE_LOCK = Mutex.new
    DATA_DIRECTORY = File.expand_path('../data', __dir__)

    class FetchError < FixerApiClient::Error; end

    class << self
      def rates
        rates_data.fetch('rates')
      end

      def symbols
        CACHE_LOCK.synchronize do
          @symbols ||= {}
          @symbols[environment] ||= read_fixture('currency_symbols.json').fetch('symbols')
        end
      end

      def rates_creation_date
        Time.at(rates_data.fetch('timestamp')).utc.to_s
      end

      private

      def rates_data
        CACHE_LOCK.synchronize do
          if tests?
            @test_rates ||= read_fixture('rates_data.json')
          else
            refresh_rates
          end
        end
      end

      def refresh_rates
        now = Time.now.to_i
        return @rates_data if @rates_data && now - @rates_data.fetch('timestamp') < CACHE_TTL

        if @retry_after && monotonic_time < @retry_after && usable_stale_rates?(now)
          return @rates_data
        end

        @rates_data = fetch_rates
        @retry_after = nil
        @rates_data
      rescue FetchError
        raise unless usable_stale_rates?(Time.now.to_i)

        @retry_after = monotonic_time + RETRY_DELAY
        @rates_data
      end

      def usable_stale_rates?(now)
        @rates_data && now - @rates_data.fetch('timestamp') <= MAX_STALE_AGE
      end

      def monotonic_time
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def fetch_rates
        response = Connection.connection.get('/latest', access_key: api_key)
        raise FetchError, "Fixer returned HTTP #{response.status}" unless response.status == 200

        data = JSON.parse(response.body, decimal_class: BigDecimal)
        raise FetchError, 'Invalid exchange-rate response' unless valid_rates?(data)

        deep_freeze(data)
      rescue Faraday::ConnectionFailed, Faraday::TimeoutError, Faraday::SSLError => e
        # Avoid including a request URL that may contain the API key.
        raise FetchError, "Fixer request failed (#{e.class})", cause: nil
      rescue JSON::ParserError
        raise FetchError, 'Fixer returned invalid JSON', cause: nil
      end

      def valid_rates?(data)
        return false unless data.is_a?(Hash) && data['success'] == true && data['base'] == 'EUR'

        timestamp = data['timestamp']
        rates = data['rates']

        timestamp.is_a?(Integer) && timestamp.positive? && timestamp <= Time.now.to_i &&
          Time.now.to_i - timestamp < CACHE_TTL &&
          rates.is_a?(Hash) && !rates.empty? && rates['EUR'] == 1 &&
          rates.values.all? { |rate| rate.is_a?(Numeric) && rate.finite? && rate.positive? }
      end

      def read_fixture(filename)
        path = File.join(DATA_DIRECTORY, environment, filename)
        deep_freeze(JSON.parse(File.read(path), decimal_class: BigDecimal))
      end

      def deep_freeze(value)
        case value
        when Hash
          value.each { |key, item| key.freeze; deep_freeze(item) }
        when Array
          value.each { |item| deep_freeze(item) }
        end
        value.freeze
      end

      def tests?
        ENV['fixer_api_client_tests'] == 'true'
      end

      def environment
        tests? ? 'test' : 'production'
      end

      def api_key
        key = ENV['FIXER_IO_API_KEY']
        raise FetchError, 'You need an API key' if key.nil? || key.strip.empty?

        key
      end
    end

    # Preserve the previous instance-level API, using the shared process cache.
    def rates
      self.class.rates
    end

    def symbols
      self.class.symbols
    end

    def rates_creation_date
      self.class.rates_creation_date
    end
  end
end
