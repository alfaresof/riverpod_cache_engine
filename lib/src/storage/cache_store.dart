/// An abstract interface that defines the required contract for any storage engine
/// used by the Riverpod Cache library.
/// All data handled by this layer must be in the form of a [Map].
abstract class CacheStore {
  /// Saves the given [data] into the local storage under the specified [key].
  ///
  /// The [data] map includes the actual payload along with the generated metadata
  /// (like createdAt and ttl).
  Future<void> write(String key, Map<String, dynamic> data);

  /// Retrieves the cached data associated with the given [key].
  ///
  /// Returns a `Map<String, dynamic>` if the data exists, or `null` if the [key]
  /// is not found in the storage.
  Future<Map<String, dynamic>?> read(String key);

  /// Removes the cached data associated with the given [key] from the storage.
  Future<void> delete(String key);

  /// Retrieves a list of all keys currently stored in the cache.
  ///
  /// This method is primarily utilized internally by the Garbage Collector to
  /// iterate over saved records and remove expired ones silently.
  Future<List<String>> getAllKeys();
}
