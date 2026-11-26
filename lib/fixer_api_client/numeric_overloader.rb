# frozen_string_literal: true

module FixerApiClient
  # Extends numeric values with currency-specific methods.
  module NumericExtensions
    refine Numeric do
      FixerApiClient::CurrencyData.symbols.each do |symbol, friendly_name|
        define_method(symbol.downcase) do
          FixerApiClient::Currency.new(self, symbol.downcase, friendly_name)
        end
      end
    end
  end
end
