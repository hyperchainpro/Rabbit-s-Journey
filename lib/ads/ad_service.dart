import 'package:flutter/foundation.dart';

import 'ad_config.dart';

/// Platform adapter for advertisements.
///
/// The game never imports an ad SDK directly, so the web build and the tests
/// stay dependency free. Implement this in a platform-specific class (see
/// `docs/ads.md` for a complete `google_mobile_ads` adapter) and register it
/// once at startup:
///
/// ```dart
/// AdService.instance.register(AdMobProvider());
/// await AdService.instance.initialize();
/// ```
abstract class AdProvider {
  Future<void> initialize();

  /// Returns `true` when an interstitial was actually displayed.
  Future<bool> showInterstitial();

  /// Returns `true` when the reward should be granted.
  Future<bool> showRewarded();
}

/// Counts finished levels, applies the frequency rules from [AdConfig] and
/// forwards to the registered [AdProvider].
class AdService {
  AdService._();

  static final AdService instance = AdService._();

  AdProvider? _provider;
  bool _initializing = false;
  int _completedLevels = 0;
  DateTime? _lastShownAt;

  bool get hasProvider => _provider != null;
  bool get adsActive => AdConfig.enabled && _provider != null;

  void register(AdProvider provider) {
    _provider = provider;
  }

  void unregister() {
    _provider = null;
  }

  Future<void> initialize() async {
    final provider = _provider;
    if (provider == null || _initializing) return;
    _initializing = true;
    try {
      await provider.initialize();
    } catch (error) {
      // Ads must never break the game loop.
      if (kDebugMode) debugPrint('Ad initialisation failed: $error');
    } finally {
      _initializing = false;
    }
  }

  /// Called once per finished level, from the result panel.
  void notifyLevelCompleted() {
    _completedLevels++;
  }

  /// Shows an interstitial when the cadence allows it. Safe to call anywhere:
  /// it resolves to `false` immediately when ads are off.
  Future<bool> maybeShowInterstitial() async {
    final provider = _provider;
    if (!AdConfig.enabled || provider == null) return false;
    if (_completedLevels == 0) return false;
    if (_completedLevels % AdConfig.interstitialEveryLevels != 0) return false;

    final last = _lastShownAt;
    if (last != null &&
        DateTime.now().difference(last).inSeconds <
            AdConfig.minimumSecondsBetweenAds) {
      return false;
    }

    try {
      final shown = await provider.showInterstitial();
      if (shown) _lastShownAt = DateTime.now();
      return shown;
    } catch (error) {
      if (kDebugMode) debugPrint('Interstitial failed: $error');
      return false;
    }
  }

  /// Optional rewarded ad (extra heart). Returns `false` when unavailable.
  Future<bool> showRewarded() async {
    final provider = _provider;
    if (!AdConfig.enabled || provider == null) return false;
    try {
      return await provider.showRewarded();
    } catch (error) {
      if (kDebugMode) debugPrint('Rewarded ad failed: $error');
      return false;
    }
  }
}
