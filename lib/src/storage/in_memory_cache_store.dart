import 'cache_store.dart';

/// محرك تخزين افتراضي يحفظ الكاش في الذاكرة العشوائية (RAM).
///
/// يتميز بسرعة فائقة ولا يحتاج إلى أي إعدادات، لكنه يفقد البيانات بمجرد إغلاق التطبيق.
/// يعتبر خياراً ممتازاً للجلسات المؤقتة (Session Cache).
class InMemoryCacheStore implements CacheStore {
  final Map<String, Map<String, dynamic>> _memory = {};

  @override
  Future<void> write(String key, Map<String, dynamic> data) async {
    _memory[key] = data;
  }

  @override
  Future<Map<String, dynamic>?> read(String key) async {
    return _memory[key];
  }

  @override
  Future<void> delete(String key) async {
    _memory.remove(key);
  }

  @override
  Future<List<String>> getAllKeys() async {
    return _memory.keys.toList();
  }
}
