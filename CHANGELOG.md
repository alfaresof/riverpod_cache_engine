## 1.0.0

* Initial Release of Riverpod Cache Engine! 🎉
* Introduced `RiverpodCache.initialize()` with `InMemoryCacheStore` as the default zero-config option.
* Added background Garbage Collector using `Timer.periodic`.
* Added `caches` extension for `Notifier` and `AsyncNotifier`.
* Support for `CacheOptions` with `ttl`, `onExpired`, and `onNull` to automatically refresh data from the background or during reads.
* Custom persistent storage ready (Hive, SharedPreferences, Isar) via implementing `CacheStore`.
* Smart logging system that auto-disables in Release Mode.


## 1.0.1

* Fixes

## 1.0.2

* Fixes