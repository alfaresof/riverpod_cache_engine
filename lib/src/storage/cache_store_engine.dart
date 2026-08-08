import 'cache_store.dart';

/// A ready-to-use storage engine that allows developers to pass storage logic
/// directly as callback functions.
///
/// This is recommended for quick setups or simple applications where
/// creating a dedicated class implementing [CacheStore] is unnecessary.
class CacheStoreEngine implements CacheStore {
  /// The callback executed to save data to the storage.
  final Future<void> Function(String key, Map<String, dynamic> data) onWrite;

  /// The callback executed to retrieve data from the storage.
  final Future<Map<String, dynamic>?> Function(String key) onRead;

  /// The callback executed to delete data from the storage.
  final Future<void> Function(String key) onDelete;

  /// The callback executed to fetch all existing keys from the storage.
  final Future<List<String>> Function() onGetAll;

  /// Creates a new [CacheStoreEngine] with the provided callback functions.
  CacheStoreEngine({
    required this.onWrite,
    required this.onRead,
    required this.onDelete,
    required this.onGetAll,
  });

  @override
  Future<void> write(String key, Map<String, dynamic> data) async {
    await onWrite(key, data);
  }

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    return await onRead(key);
  }

  @override
  Future<void> delete(String key) async {
    await onDelete(key);
  }

  @override
  Future<List<String>> getAllKeys() async {
    return await onGetAll();
  }
}
