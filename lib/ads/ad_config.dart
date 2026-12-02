/// Advertising configuration.
///
/// The game ships with ads **disabled** and without any ad SDK: no network
/// calls, no tracking, nothing to strip from a privacy policy. Everything is
/// ready to switch on once real ad unit ids exist (see `docs/ads.md`).
class AdConfig {
  const AdConfig._();

  /// Master switch. Ads only appear while a provider is registered, so this
  /// alone never causes a request.
  static const bool enabled = false;

  /// Google's public test ids. Replace with your own units before release;
  /// test ids never earn money and must not ship.
  static const String androidBannerUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String androidInterstitialUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String androidRewardedUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  /// Show an interstitial after this many finished levels, never between two
  /// attempts of the same level.
  static const int interstitialEveryLevels = 3;

  /// Minimum delay between two interstitials, so a retry spree cannot turn
  /// into a wall of ads.
  static const int minimumSecondsBetweenAds = 120;

  /// The game is rated 3+, so ad requests must be tagged as child directed.
  static const bool childDirected = true;

  /// Rewarded ad for an optional extra heart on the game-over panel.
  static const bool rewardExtraHeart = true;
}
