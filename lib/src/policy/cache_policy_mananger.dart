/// A utility class responsible for managing cache metadata and TTL validation.
///
/// It handles wrapping the original data with timestamps and extracting it safely,
/// ensuring the original JSON keys never conflict with the cache metadata.
class CachePolicyManager {
  // Keys used internally to store metadata.
  static const String _kCreatedAt = '__created_at';
  static const String _kTtlSeconds = '__ttl_seconds';
  static const String _kPayload = 'payload';

  /// Wraps the user's original [data] with timestamp metadata.
  ///
  /// This is used internally before sending the data to the Storage engine.
  static Map<String, dynamic> wrap(Map<String, dynamic> data, Duration ttl) {
    return {
      _kCreatedAt: DateTime.now().toIso8601String(),
      _kTtlSeconds: ttl.inSeconds,
      _kPayload: data,
    };
  }

  /// Checks whether the [wrappedData] has exceeded its Time-To-Live (TTL).
  ///
  /// Returns `true` if the cache is expired or if the data structure is invalid/corrupted.
  /// Returns `false` if the cache is still valid.
  static bool isExpired(Map<String, dynamic> wrappedData) {
    try {
      final createdAtStr = wrappedData[_kCreatedAt] as String?;
      final ttlSeconds = wrappedData[_kTtlSeconds] as int?;

      // If metadata is missing, treat it as expired for safety.
      if (createdAtStr == null || ttlSeconds == null) return true;

      final createdAt = DateTime.parse(createdAtStr);
      final expiryDate = createdAt.add(Duration(seconds: ttlSeconds));

      // Check if the current time has passed the calculated expiry date.
      return DateTime.now().isAfter(expiryDate);
    } catch (e) {
      // In case of parsing errors, it's safer to consider the cache expired.
      return true;
    }
  }

  /// Extracts the original data payload from the [wrappedData].
  ///
  /// This safely removes the metadata before handing the data back to the application.
  static Map<String, dynamic> extractPayload(Map<String, dynamic> wrappedData) {
    final payload = wrappedData[_kPayload];
    if (payload is Map) {
      // Hive يخزن الخرائط المتداخلة كـ Map<dynamic, dynamic> لذلك يجب تحويلها بأمان
      return Map<String, dynamic>.from(payload);
    }
    return {};
  }
}
