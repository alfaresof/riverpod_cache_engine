// lib/src/policy/cache_options.dart

/// Configuration options for cache behavior.
///
/// Developers pass this object when saving or loading data to determine
/// how long the cache should live and what to do if it expires.
class CacheOptions {
  /// The duration for which the cached data remains valid (Time-To-Live).
  /// Defaults to 1 hour if not specified.
  final Duration ttl;

  /// An optional callback triggered when the cache is found to be expired.
  ///
  /// If provided, the library will execute this function to fetch fresh data
  /// (e.g., from an API), save the new data to the cache automatically,
  /// and update the Riverpod state seamlessly.
  ///
  /// If [null], the expired cache will simply be deleted and `null` will be returned.
  final Future<Map<String, dynamic>> Function()? onExpired;

  /// An optional callback triggered when the cache is not found (null).
  ///
  /// This allows the library to fetch data automatically if the cache is empty.
  final Future<Map<String, dynamic>> Function()? onNull;

  /// Creates a new [CacheOptions] instance.
  const CacheOptions({
    this.ttl = const Duration(hours: 1),
    this.onExpired,
    this.onNull,
  });
}
