// lib/src/core/cache_extension.dart
// ignore_for_file: invalid_use_of_protected_member

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../init/riverpod_cache_init.dart';
import '../policy/cache_options.dart';
import '../policy/cache_policy_mananger.dart';

/// The central controller that provides cache functionality to any Notifier.
///
/// It utilizes the globally initialized [CacheStore] to save and load data.
class CacheController {
  /// سجل الذاكرة المؤقت لحفظ دوال التحديث (onExpired) لتستخدمها أداة التنظيف في الخلفية
  static final Map<String, Future<Map<String, dynamic>> Function()>
  refreshCallbacks = {};

  /// The [Ref] associated with the Notifier, allowing potential future
  /// integrations with other providers if needed.
  final Ref ref;

  /// Creates a new [CacheController]. Usually created automatically via the extensions.
  CacheController(this.ref);

  /// Saves the [data] into the cache using the specified [key].
  ///
  /// You can customize the Time-To-Live and behavior using [options].
  Future<void> write(
    String key,
    Map<String, dynamic> data, {
    CacheOptions options = const CacheOptions(),
  }) async {
    assert(key.trim().isNotEmpty, 'Cache key cannot be empty');

    // حفظ دالة التحديث في الذاكرة لتستخدمها أداة التنظيف الخلفية
    if (options.onExpired != null) {
      refreshCallbacks[key] = options.onExpired!;
    }

    final store = RiverpodCache.instanceStore;
    final wrappedData = CachePolicyManager.wrap(data, options.ttl);

    try {
      await store.write(key, wrappedData);
      RiverpodCache.log(
        '💾 WRITE | Successfully wrote key [$key]. Data: $data',
      );
    } catch (e) {
      RiverpodCache.log(
        'WRITE Failed for key [$key]. Details: $e',
        isError: true,
      );
    }
  }

  /// Reads and returns the data from the cache using the specified [key].
  Future<Map<String, dynamic>?> read(
    String key, {
    CacheOptions options = const CacheOptions(),
  }) async {
    assert(key.trim().isNotEmpty, 'Cache key cannot be empty');

    // تسجيل دالة التحديث في الذاكرة لو تم تمريرها وقت القراءة (لتستفيد منها أداة التنظيف لاحقاً)
    if (options.onExpired != null) {
      refreshCallbacks[key] = options.onExpired!;
    }

    final store = RiverpodCache.instanceStore;

    try {
      final wrappedData = await store.read(key);

      if (wrappedData != null) {
        final isExpired = CachePolicyManager.isExpired(wrappedData);

        if (!isExpired) {
          return CachePolicyManager.extractPayload(wrappedData);
        } else {
          // الكاش منتهي الصلاحية، نتحقق إذا كانت هناك دالة تحديث ممررة أو محفوظة
          final callback = options.onExpired ?? refreshCallbacks[key];
          if (callback != null) {
            RiverpodCache.log(
              '📖 READ (Expired) | Key: [$key] is expired. Calling onExpired...',
            );
            final freshData = await callback();

            final oldTtl = wrappedData['__ttl_seconds'] as int? ?? 3600;
            final newWrapped = CachePolicyManager.wrap(
              freshData,
              Duration(seconds: oldTtl),
            );
            await store.write(key, newWrapped);
            RiverpodCache.log(
              '✅ REFRESH | Successfully refreshed key [$key]. Data: $freshData',
            );

            return freshData;
          } else {
            RiverpodCache.log(
              '🗑️ DELETE (Expired) | Key: [$key] is expired (No onExpired found). Deleting...',
            );
            await delete(key);
            return null;
          }
        }
      } else {
        // الكاش غير موجود (Null)، نتحقق من وجود دالة onNull
        if (options.onNull != null) {
          RiverpodCache.log(
            '📖 READ (Miss) | Key: [$key] not found. Calling onNull...',
          );
          final freshData = await options.onNull!();

          // حفظ البيانات الجديدة بناءً على الـ TTL
          final newWrapped = CachePolicyManager.wrap(freshData, options.ttl);
          await store.write(key, newWrapped);
          RiverpodCache.log(
            '✅ FETCH (onNull) | Successfully fetched and saved key [$key]. Data: $freshData',
          );

          return freshData;
        }
      }
    } catch (e) {
      RiverpodCache.log(
        'READ Failed for key [$key]. Details: $e',
        isError: true,
      );
    }

    return null;
  }

  /// Manually deletes the cache entry associated with the [key].
  Future<void> delete(String key) async {
    assert(key.trim().isNotEmpty, 'Cache key cannot be empty');
    final store = RiverpodCache.instanceStore;
    try {
      await store.delete(key);
      refreshCallbacks.remove(key); // تنظيف الذاكرة
      RiverpodCache.log('🗑️ DELETE | Successfully deleted key [$key].');
    } catch (e) {
      RiverpodCache.log(
        'DELETE Failed for key [$key]. Details: $e',
        isError: true,
      );
    }
  }
}

/// An extension that seamlessly injects the [CacheController] into all standard [Notifier]s.
extension NotifierCacheExtension on Notifier<dynamic> {
  /// Gives you direct access to read, write, and delete cache records.
  ///
  /// Example:
  /// ```dart
  /// await caches.write('my_key', {'name': 'Ali'});
  /// final data = await caches.read('my_key');
  /// ```
  CacheController get caches => CacheController(ref);
}

/// An extension that seamlessly injects the [CacheController] into all [AsyncNotifier]s.
extension AsyncNotifierCacheExtension on AsyncNotifier<dynamic> {
  /// Gives you direct access to read, write, and delete cache records.
  CacheController get caches => CacheController(ref);
}
