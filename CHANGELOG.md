# Changelog

## 0.2.1 (2026-11-26)

### Fixed

- Corrected GitHub repository URLs in the gem metadata and documentation.

## 0.2.0 (2026-11-26)

### Added

- Reintroduced arithmetic operations (`+`, `-`, `*`, `/`).
- Added automatic currency conversion when performing arithmetic between different currencies, preserving the leftmost currency.
- Added currency comparisons through Ruby's `Comparable` module.
- Added support for numeric methods through `method_missing` and `respond_to_missing?`.
- Reintroduced rounding while preserving the currency context.
- Added a generic `convert_to` method.
- Added `BigDecimal` support for monetary values and exchange rates.
- Added thread-safe in-memory caching using `Mutex`.
- Added stale exchange-rate fallback when the API is unavailable.
- Added retry delay after failed API requests.
- Added custom exceptions for API and data retrieval failures.
- Added API response and timestamp validation.
- Added RSpec coverage for exchange-rate caching.

### Changed

- Replaced filesystem-based exchange-rate caching with in-memory caching.
- Exchange rates are now fetched lazily and refreshed every 24 hours.
- Currency symbols are loaded from bundled, read-only JSON resources.
- Replaced global `Numeric` monkey-patching with Ruby refinements.
- Improved decimal precision by parsing raw JSON responses directly into `BigDecimal`.
- Currency conversions now use a consistent exchange-rate snapshot per operation.
- Cached data is recursively frozen to prevent accidental modifications.
- Changed the default API endpoint to HTTPS.
- Improved network error handling and API key validation.
- Improved documentation and usage examples.

### Removed

- Runtime filesystem writes.
- Per-instance exchange-rate memoization.
- Unnecessary JSON serialization and parsing.
- Unnecessary Faraday middleware usage.
- Dependency on writable gem installation directories.

### Breaking changes

- Currency extensions must be explicitly enabled using `using FixerApiClient::NumericExtensions`.
- Currency values are now represented by `BigDecimal` instead of standard integer or floating-point values.
- Multiplication between two currencies raises a `TypeError`.
- Division between two currencies returns a dimensionless `BigDecimal` ratio.
- Exchange-rate caches are no longer persisted across application restarts.
- Cached currency data is immutable.

## 0.1.2 (2021-03-26)

- Removed arithmetic operations.
- Removed built-in rounding in favor of `currency.value.round(2)`.
- Removed the `byebug` dependency.

## 0.1.1 (2021-01-11)

- Fixed issues with test data.
- Fixed automatic updates for exchange rates older than one day.

## 0.1.0 (2020-03-18)

- Initial release.
