## 1.0.0

* Initial Release of Riverpod Cache! 🎉
* Introduced `RiverpodCache.initialize()` with `InMemoryCacheStore` as the default zero-config option.
* Added background Garbage Collector using `Timer.periodic`.
* Added `ref.caches` extension for `Notifier` and `AsyncNotifier`.
* Support for `CacheOptions` with `ttl`, `onExpired`, and `onNull` to automatically refresh data from the background or during reads.
* Smart logging system that auto-disables in Release Mode.
