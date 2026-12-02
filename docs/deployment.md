# Release guide — Google Play

The project ships with release signing, R8 shrinking, adaptive icons, an Android
12+ splash screen and Fastlane lanes.

## 1. One-time keystore

```bash
keytool -genkeypair -v -keystore upload-keystore.jks -keyalg RSA \
  -keysize 2048 -validity 10000 -alias upload
```

Store `upload-keystore.jks` and its passwords in a password manager. Losing the
upload key means a Play Console key reset request.

## 2. Signing configuration

```bash
cp android/key.properties.example android/key.properties
```

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

`android/key.properties` and `*.jks` are git-ignored. If the file is missing the
release build logs a warning-free fallback to debug signing, which is only fine
for local smoke tests — Play will reject debug-signed uploads.

## 3. Versioning

`pubspec.yaml` drives the version: `version: 1.0.0+1` → `versionName 1.0.0`,
`versionCode 1`. Increment the build number (`+1` → `+2`) for **every** upload;
Play rejects duplicate version codes.

## 4. Build and verify locally

```bash
flutter analyze
flutter build appbundle --release
# → build/app/outputs/bundle/release/app-release.aab
flutter build apk --release      # optional device test
```

If `flutter build appbundle` reports a missing Android SDK, install the Android
command-line tools and set `ANDROID_HOME` (or open the project once in Android
Studio).

## 5. Icons and splash

Replacing artwork:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

- `assets/branding/app_icon.png` — 1024 × 1024, square, no transparency.
- `assets/branding/app_icon_foreground.png` — 1024 × 1024 with the motif inside
  the centre ~62 % safe zone (used for the adaptive icon and the Android 12
  splash).
- `assets/branding/feature_graphic.png` — 1024 × 500 for the store listing.

## 6. Fastlane automation

```bash
cd fastlane
bundle install
export PLAY_STORE_JSON_KEY=/absolute/path/play-service-account.json
bundle exec fastlane android check      # pub get + analyze
bundle exec fastlane android build_aab  # signed AAB only
bundle exec fastlane android internal   # build + upload to internal track
bundle exec fastlane android promote    # internal → production
```

Create the service-account key in Google Cloud Console (Cloud Key
Management → Service accounts → JSON), then in Play Console grant that service
account **Release to testing tracks** and **Manage production releases** for the
app. Never commit the JSON key; on CI store it as a secret and write it to a
temporary file at runtime.

## 7. Play Console listing checklist

- Store listing: short description, full description, app icon, feature graphic,
  at least 2 phone screenshots (landscape).
- Content rating questionnaire: no ads, no purchases, no user data collection.
- Data safety: the game stores progress locally only (`shared_preferences`); no
  network, no analytics, no third-party SDKs.
- Privacy policy: required even when no data leaves the device — host a short
  statement saying progress stays on the device.
- Target audience: 3+; declare that the app does not appeal to children with ads
  or purchases (it has neither).
- Testing track: internal → closed → production.

## 8. CI sample (GitHub Actions)

```yaml
name: release
on:
  workflow_dispatch:
jobs:
  android:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-java@v4
        with: { distribution: temurin, java-version: "17" }
      - uses: subosito/flutter-action@v2
        with: { channel: stable }
      - run: flutter pub get
      - run: flutter analyze
      - name: Restore keystore
        run: echo "${{ secrets.KEYSTORE_BASE64 }}" | base64 -d > android/upload-keystore.jks
      - name: Write key.properties
        run: |
          cat > android/key.properties <<'EOF'
          storePassword=${{ secrets.STORE_PASSWORD }}
          keyPassword=${{ secrets.KEY_PASSWORD }}
          keyAlias=upload
          storeFile=upload-keystore.jks
          EOF
      - run: flutter build appbundle --release
      - run: cd fastlane && bundle install
      - name: Upload to Play internal
        env:
          PLAY_STORE_JSON_KEY: ${{ github.workspace }}/play-key.json
        run: |
          echo "${{ secrets.PLAY_STORE_JSON_KEY }}" > play-key.json
          cd fastlane && bundle exec fastlane android internal
```

## 9. Post-launch

- Watch Android vitals for ANRs/startup time; the game targets 60 fps on low-end
  hardware, so keep the physics and rendering budget flat.
- Crash-free sessions and retention come from Play Console — no SDK needed.
- Future work worth doing: real sprite artwork from `docs/image-prompts.md` and
  level tuning after play-testing. Audio already ships as generated chiptune
  music and effects (`lib/audio/`), with separate music and sound switches.

## 10. Web (Freebuff Sites)

### Build

```bash
./tool/build_web.sh
```

The script runs `pub get`, `analyze`, `test`, `flutter build web --release`, then
trims the output. Trimming matters:

- `build/web/canvaskit/` (~37 MB) is removed. `flutter_bootstrap.js` embeds the
  engine revision and no `useLocalCanvasKit` flag, so the loader fetches
  CanvasKit from `https://www.gstatic.com/flutter-canvaskit/<engineRevision>/`.
- `*.symbols`, `*.map`, `flutter_service_worker.js` and hidden files are removed
  because hosting rejects debug symbol/source-map artifacts and hidden files.
- Result: ~4.3 MB across 18 files.

If you need the game to work fully offline, rebuild without the `canvaskit`
deletion (and without `--pwa-strategy none`) and host on a plan that allows the
larger bundle.

### Deploy

```bash
npx wrangler deploy --config web_deploy/deploy.json   # or use Freebuff Sites
```

`web_deploy/deploy.json` is a Sites manifest:

```json
{
  "entrypoint": "worker.js",
  "compatibilityDate": "2026-11-26",
  "modules": [{ "name": "worker.js", "type": "esm", "path": "./worker.js" }],
  "assetsDirectory": "../build/web",
  "spa": true
}
```

`web_deploy/worker.js` simply proxies to `env.ASSETS`; `spa: true` makes unknown
paths fall back to `index.html` so client-side navigation always resolves.

### Environments

| Environment | URL | Notes |
| --- | --- | --- |
| Production | <https://rabbit-s-journey-ndz8nc.freebuff.site> | publish on request |
| Preview | <https://rabbit-s-journey-ndz8nc-preview.freebuff.site> | per-change previews |

After every deploy, hard-reload the page (the edge caches assets with
`must-revalidate`) and confirm the console is clean. Note that the production and
preview environments share nothing: deploying code does not republish an
unpublished environment.

### Web-specific behaviour

- Orientation lock and immersive system UI are skipped on web (`kIsWeb`).
- System sounds and haptics are skipped on web instead of throwing a
  missing-plugin error.
- The HUD switches to a compact two-row layout below 620 px width, and the level
  map switches from four columns to a 2×2 grid in portrait.
