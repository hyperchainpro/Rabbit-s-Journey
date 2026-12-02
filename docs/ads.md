# Ads integration

The game ships **without ads and without an ad SDK**. No network requests, no
tracking, nothing to strip from a privacy policy. The plumbing is already in
place so ads can be turned on later without touching the game loop.

Two independent paths exist:

| Platform | Where | State |
| --- | --- | --- |
| Android / iOS | `lib/ads/ad_service.dart` + an `AdProvider` | interface ready, no SDK dependency |
| Web | `web/ads.js` | script loaded, inert until configured |

## How the game asks for ads

`AdService` counts finished levels and applies the rules in
`lib/ads/ad_config.dart`:

| Setting | Default | Meaning |
| --- | --- | --- |
| `enabled` | `false` | master switch |
| `interstitialEveryLevels` | `3` | only after every third finished level |
| `minimumSecondsBetweenAds` | `120` | never two ads within two minutes |
| `childDirected` | `true` | tag requests for a 3+ audience |
| `rewardExtraHeart` | `true` | reserved for an optional rewarded heart |

The only call site is `GameScreen._goToNextLevel`, i.e. an interstitial can only
appear **between** levels, never during a run and never above the result panel.
`AdService` also swallows provider errors so a broken ad network cannot break
the game.

## Android: Google Mobile Ads (AdMob)

### 1. Add the SDK

```bash
flutter pub add google_mobile_ads
```

### 2. Manifest

`android/app/src/main/AndroidManifest.xml` already declares `INTERNET`. Add the
app id inside `<application>` (the value comes from the AdMob console):

```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY"/>
```

The SDK merges `com.google.android.gms.permission.AD_ID` itself; declare it
explicitly if your Play data-safety form needs it.

### 3. Implement the provider

Create `lib/ads/admob_provider.dart`:

```dart
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_config.dart';
import 'ad_service.dart';

class AdMobProvider implements AdProvider {
  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;

  @override
  Future<void> initialize() async {
    await MobileAds.instance.initialize();
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        tagForChildDirectedTreatment:
            AdConfig.childDirected ? TagForChildDirectedTreatment.yes
                                   : TagForChildDirectedTreatment.unspecified,
      ),
    );
    await _loadInterstitial();
    await _loadRewarded();
  }

  Future<void> _loadInterstitial() async {
    await InterstitialAd.load(
      adUnitId: AdConfig.androidInterstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  Future<void> _loadRewarded() async {
    await RewardedAd.load(
      adUnitId: AdConfig.androidRewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewarded = ad,
        onAdFailedToLoad: (_) => _rewarded = null,
      ),
    );
  }

  @override
  Future<bool> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null) {
      await _loadInterstitial();
      return false;
    }
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitial = null;
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        _interstitial = null;
      },
    );
    await ad.show();
    return true;
  }

  @override
  Future<bool> showRewarded() async {
    final ad = _rewarded;
    if (ad == null) return false;
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewarded = null;
        _loadRewarded();
      },
    );
    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    return earned;
  }
}
```

### 4. Register it once at startup

In `lib/main.dart`, after `WidgetsFlutterBinding.ensureInitialized()`:

```dart
import 'ads/ad_config.dart';
import 'ads/ad_service.dart';
import 'ads/admob_provider.dart';

if (AdConfig.enabled) {
  AdService.instance.register(AdMobProvider());
  await AdService.instance.initialize();
}
```

### 5. Flip the switch

Set `AdConfig.enabled = true` and replace the test unit ids with your own.
The ids currently in `ad_config.dart` are Google's **test** ids: they always
fill, never earn, and must not ship.

### 6. Consent and policy (required before publishing)

- 3+ / Designed for Families: keep `childDirected: true` and use
  `TagForChildDirectedTreatment.yes`; the app must not request personalised ads.
- EEA/UK: gather consent with Google's UMP SDK before the first request.
- Play Console: declare advertising in the data-safety form and provide a
  privacy policy.
- Interstitials must never interrupt gameplay — the current cadence already
  enforces that.

## Web: `ads.js`

`web/ads.js` is loaded by `web/index.html` and does nothing until configured:

```html
<script>
  window.RABBIT_ADS = {
    enabled: true,
    provider: 'adsense',
    client: 'ca-pub-0000000000000000',
    slot: '1234567890',
    position: 'bottom'
  };
</script>
<script src="ads.js" defer></script>
```

What it does:

- injects AdSense only when `enabled` **and** `client` **and** `slot` are set;
- reserves a 60 px strip at the top or bottom and dispatches `resize` so Flutter
  reflows the canvas around it instead of being covered;
- exposes `window.RabbitAds.showBanner()`, `hideBanner()` and
  `showInterstitial()` for host pages;
- logs a line in the console while `testMode` is true.

`showInterstitial()` currently resolves to `false` on purpose: AdSense has no
interstitial format for canvas games. Use Google Ad Manager, or render your own
full-screen HTML creative, before relying on it.

Requirements on the web side: an approved AdSense account, a live
`ads.txt` served from the site root, and a privacy policy. Do not enable the
script on a site that does not meet those requirements.

## Testing ads without publishing

- Android: keep `AdConfig.enabled = true` with the test unit ids and run
  `flutter run` on an emulator — test ads always fill.
- Web: set `enabled: true` in `index.html` with a slot from a test account.
- The Flutter tests and the web build never initialise a provider, so they stay
  offline and instant.
