# frozen_string_literal: true

require 'bigdecimal'

module FixerApiClient
  # Represents a currency with conversion, arithmetic,
  # comparison, and numeric delegation capabilities.
  class Currency
    include Comparable

    BASE_CURRENCY = 'EUR'

    CURRENCY_PRESERVING_METHODS = %i[
      abs
      round
      ceil
      floor
      truncate
      +@
      -@
    ].freeze

    attr_reader :value, :symbol, :friendly_name

    def initialize(value, symbol, friendly_name)
      @value = to_decimal(value)
      @symbol = symbol.downcase
      @friendly_name = friendly_name
    end

    def inspect
      "#{value.to_s('F')} #{friendly_name}"
    end

    alias to_s inspect

    # Arithmetic operators

    def +(other)
      with_value(value + normalize_argument(other))
    end

    def -(other)
      with_value(value - normalize_argument(other))
    end

    def *(other)
      raise TypeError, 'Cannot multiply two currencies' if other.is_a?(Currency)

      with_value(value * normalize_argument(other))
    end

    def /(other)
      divisor = normalize_argument(other)

      raise ZeroDivisionError, 'Divided by zero' if divisor.zero?

      result = value / divisor

      return result if other.is_a?(Currency)

      with_value(result)
    end

    # Comparison

    def <=>(other)
      return nil unless other.is_a?(Currency) || other.is_a?(Numeric)

      value <=> normalize_argument(other)
    end

    # Currency conversion

    def convert_to(target_symbol)
      target_symbol = target_symbol.upcase

      return self if symbol.upcase == target_symbol

      friendly_name = CurrencyData.symbols.fetch(target_symbol)
      rates = CurrencyData.rates
      new_value = to_base(rates) * rate_for(target_symbol, rates)

      self.class.new(new_value, target_symbol, friendly_name)
    end

    CurrencyData.symbols.each_key do |symbol|
      define_method("to_#{symbol.downcase}") do
        convert_to(symbol)
      end
    end

    private

    def to_decimal(number)
      case number
      when BigDecimal
        number
      when Rational
        BigDecimal(number, 32)
      else
        BigDecimal(number.to_s)
      end
    end

    def with_value(new_value)
      self.class.new(new_value, symbol, friendly_name)
    end

    def normalize_argument(other)
      case other
      when Currency
        other.convert_to(symbol).value
      when Numeric
        to_decimal(other)
      else
        raise TypeError, "Unsupported operand: #{other.class}"
      end
    end

    def to_base(rates)
      return value if symbol.upcase == BASE_CURRENCY

      value / rate_for(symbol, rates)
    end

    def rate_for(currency_symbol, rates)
      to_decimal(rates.fetch(currency_symbol.upcase))
    end

    def method_missing(method_name, *args, **kwargs, &block)
      return super unless value.respond_to?(method_name)

      result = value.public_send(
        method_name, *args, **kwargs, &block
      )

      if CURRENCY_PRESERVING_METHODS.include?(method_name) &&
         result.is_a?(Numeric)
        with_value(result)
      else
        result
      end
    end

    def respond_to_missing?(method_name, include_private = false)
      value.respond_to?(method_name) || super
    end
  end
end
