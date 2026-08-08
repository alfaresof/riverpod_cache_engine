// lib/src/init/riverpod_cache_init.dart

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../policy/cache_policy_mananger.dart';
import '../storage/cache_store.dart';
import '../storage/in_memory_cache_store.dart';
import '../core/cache_extension.dart';

/// The central initialization class for the Riverpod Cache library.
///
/// This class handles global configurations and sets up the Garbage Collection (GC)
/// mechanism. It ensures that expired cache data is periodically removed from
/// the device's storage without affecting the application's UI performance.
class RiverpodCache {
  // A reserved key used to store the timestamp of the last cleanup operation.
  static const String _kLastCleanupKey = '__riverpod_cache_last_cleanup';

  // Keeps a reference to the active timer so it can be cancelled if needed.
  static Timer? _gcTimer;

  /// The global store instance used by [CacheController] and Extensions.
  static late final CacheStore instanceStore;

  /// Determines if logging is enabled.
  static bool _debug = false;

  /// Internal logger for the library.
  static void log(String message, {bool isError = false}) {
    if (_debug) {
      final prefix = isError ? '[RiverpodCache] 🚨 ERROR |' : '[RiverpodCache]';
      debugPrint('$prefix $message');
    }
  }

  /// Initializes the cache system and starts the periodic Garbage Collector.
  ///
  /// This method should be called exactly once in your `main.dart` before `runApp()`.
  ///
  /// - [store]: The storage engine used across the app (used to read and delete keys).
  /// - [cleanupInterval]: How often the garbage collector should run. Defaults to 24 hours.
  /// - [debug]: Whether to print internal library logs. Defaults to [kDebugMode].
  static Future<void> initialize({
    CacheStore? store,
    Duration cleanupInterval = const Duration(hours: 24),
    bool? debug,
  }) async {
    try {
      // إعداد وضع الـ Debug
      _debug = debug ?? kDebugMode;
      log('🚀 INIT | Starting initialization...');

      // إذا لم يمرر المبرمج محرك تخزين، نستخدم الذاكرة العشوائية تلقائياً
      final actualStore = store ?? InMemoryCacheStore();

      // Save the store globally for the Extensions to use.
      instanceStore = actualStore;

      // 1. التحقق الأول: عمل فحص فوري عند تشغيل التطبيق.
      await _checkAndRunGC(actualStore, cleanupInterval);

      // 2. إعداد المؤقت للعمل في الخلفية.
      _gcTimer?.cancel();
      _gcTimer = Timer.periodic(cleanupInterval, (timer) {
        _checkAndRunGC(actualStore, cleanupInterval);
      });

      log(
        '✅ INIT | Initialization successful. Using ${actualStore.runtimeType}.',
      );
    } catch (e) {
      log('Failed to initialize RiverpodCache. Details: $e', isError: true);
    }
  }

  /// A helper method that validates whether the cleanup interval has passed.
  ///
  /// If the time elapsed since the last cleanup exceeds the [cleanupInterval],
  /// it triggers the background garbage collector.
  static Future<void> _checkAndRunGC(
    CacheStore store,
    Duration cleanupInterval,
  ) async {
    final lastCleanupData = await store.read(_kLastCleanupKey);
    final now = DateTime.now();

    // 1. التحقق الأول: هل توجد بيانات تنظيف سابقة؟
    if (lastCleanupData == null) {
      // إذا كان null، فهذا يعني أن التطبيق يعمل لأول مرة، يجب أن ننفذ التنظيف فوراً.
      Future.microtask(() => _runGarbageCollector(store, now));
      return;
    }

    // 2. التحقق الثاني: هل يوجد حقل 'timestamp'؟
    final lastCleanupIso = lastCleanupData['timestamp'] as String?;
    if (lastCleanupIso == null) {
      log(
        'Metadata [timestamp] is missing from storage. Forcing cleanup.',
        isError: true,
      );
      Future.microtask(() => _runGarbageCollector(store, now));
      return;
    }

    // 3. التحقق الثالث: هل صيغة الوقت صحيحة وقابلة للتحويل؟
    final lastCleanupTime = DateTime.tryParse(lastCleanupIso);
    if (lastCleanupTime == null) {
      log(
        'Cannot parse time string ($lastCleanupIso). Forcing cleanup.',
        isError: true,
      );
      Future.microtask(() => _runGarbageCollector(store, now));
      return;
    }

    // 4. التحقق الأخير: هل مرت المدة المحددة؟
    if (now.difference(lastCleanupTime) >= cleanupInterval) {
      Future.microtask(() => _runGarbageCollector(store, now));
      return;
    }

    // إذا وصل الكود إلى هنا، فهذا يعني أن المدة لم تنقضِ بعد. لن نفعل شيئاً (تخطي).
  }

  /// The background task that iterates over all saved keys and deletes expired ones.
  ///
  /// This method processes keys asynchronously and yields execution to the event loop
  /// using `Future.delayed(Duration.zero)`. This guarantees a smooth 60fps/120fps
  /// UI experience, even if there are thousands of cached records to process.
  static Future<void> _runGarbageCollector(
    CacheStore store,
    DateTime now,
  ) async {
    try {
      final keys = await store.getAllKeys();

      for (final key in keys) {
        // Skip our internal reserved key
        if (key == _kLastCleanupKey) continue;

        final cachedData = await store.read(key);
        if (cachedData != null) {
          final isExpired = CachePolicyManager.isExpired(cachedData);
          if (isExpired) {
            // نتحقق إذا كان المبرمج قد حدد دالة تحديث (onExpired) لهذا المفتاح
            final callback = CacheController.refreshCallbacks[key];

            if (callback != null) {
              log(
                '🔄 GC (Timer) | Key: [$key] is expired. Calling onExpired...',
              );
              try {
                // استدعاء جلب البيانات الجديدة
                final freshData = await callback();

                // إعادة التغليف بنفس فترة الـ TTL السابقة
                final oldTtlSeconds =
                    cachedData['__ttl_seconds'] as int? ?? 3600;
                final newWrappedData = CachePolicyManager.wrap(
                  freshData,
                  Duration(seconds: oldTtlSeconds),
                );

                // حفظ البيانات الجديدة
                await store.write(key, newWrappedData);
                log(
                  '✅ GC (Timer) | Successfully refreshed and saved Key: [$key]. Data: $freshData',
                );
              } catch (e) {
                log(
                  'GC (Timer) Failed to execute onExpired for [$key]. Details: $e',
                  isError: true,
                );
              }
            } else {
              log(
                '🗑️ GC (Timer) | Key: [$key] is expired (No onExpired found). Deleting...',
              );
              try {
                await store.delete(key);
              } catch (e) {
                log(
                  'GC (Timer) Failed to delete expired key [$key]. Details: $e',
                  isError: true,
                );
              }
            }
          }
        }

        // Yield execution to the event loop to prevent UI jank.
        await Future.delayed(Duration.zero);
      }

      // Save the timestamp of this successful cleanup operation.
      await store.write(_kLastCleanupKey, {'timestamp': now.toIso8601String()});
      log('🧹 GC (Timer) | Cleanup cycle finished successfully.');
    } catch (e) {
      log(
        'GC (Timer) Critical failure during garbage collection. Details: $e',
        isError: true,
      );
    }
  }

  /// Disposes the periodic garbage collector timer.
  ///
  /// Call this method if you need to stop the background cleanup service
  /// (e.g., during testing or when tearing down the application environment).
  static void dispose() {
    _gcTimer?.cancel();
    _gcTimer = null;
  }
}
