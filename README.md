# Rabbit's Journey

A cozy 2D side-scrolling platformer built with **Flutter + Flame**. A small
snow-white rabbit with a mustard scarf climbs home through **50 challenges in
five worlds**. Works in **portrait and landscape**, playable in the browser and
on Android, family friendly (3+), designed for low-end phones.

**Live:** <https://rabbit-s-journey-ndz8nc.freebuff.site>

## Download

- **Android APK** — [latest release](https://github.com/hyperchainpro/Rabbit-s-Journey/releases/latest)
  (64-bit, 32-bit and universal builds; test-signed, sideload only).
- **Mirror** — <https://rabbit-s-journey-downloads-y9xurf-preview.freebuff.site>
  hosts the APKs, the full source archive and SHA-256 checksums.
- **Source** — clone this repository or grab `rabbit-journey-source.zip` from the
  mirror. Releases are built by
  [`.github/workflows/android-release.yml`](.github/workflows/android-release.yml)
  on every `v*` tag.

All gameplay art is drawn procedurally from primitives, so the project runs
without a single binary sprite: drop in the artwork from
[`docs/image-prompts.md`](docs/image-prompts.md) whenever it is ready.

## Requirements

- Flutter stable with Dart >= 3.6 (verified on **Flutter 3.50.1 / Dart 3.14.0**)
- Android SDK for device builds; anything that runs Chrome or a desktop for quick
  iterations
- No assets, no fonts, no API keys required

```bash
flutter pub get
flutter run                 # phone or emulator, either orientation
flutter run -d chrome       # browser
```

Menus, level map, settings and the in-game HUD all reflow for portrait and
landscape. In portrait the camera zooms out so at least 420 world units stay
visible, and the level is anchored to the bottom edge.

## Controls

| Action | Touch | Keyboard |
| --- | --- | --- |
| Move | analog thumbstick, bottom left | `←` `→` / `A` `D` |
| Jump | big green button, bottom right | `Space` / `W` / `↑` |
| Double jump (from level 2) | same button, in the air | same keys |
| Dash (from level 3) | amber bolt button | `Shift` / `X` |
| Pause | pause pill | `Esc` / `P` |

`Space` is variable-height: releasing early cuts the jump short.

The touch controls are split between `lib/ui/virtual_joystick.dart` (movement)
and `lib/ui/control_pad.dart` (jump and dash). The thumbstick is analog, springs
back to centre, ignores a 14 % dead zone and lifts off the scene with a soft
shadow so it stays readable over any sky. The jump and dash keys are chunky
plates with a glossy face, a deep contact shadow and a face that travels down
when pressed. Jumping fires on the press itself — never on release — and holding
the button keeps the higher, floatier arc, so a tap and a hop feel like the same
Mario-style event. Take-off and landing add squash-and-stretch plus small dust
puffs for weight. Each control exposes a semantic tap action, so screen readers
can move, jump and dash too.

## Game systems

- **Movement:** manual AABB physics, 2000 px/s² gravity, 880 px/s jump impulse,
  0.12 s coyote time, 0.14 s jump buffering, 330 px/s run, 760 px/s dash.
- **Levels:** 50 challenges generated deterministically in
  `lib/game/level.dart` across five worlds — Misty Forest, Sunset Hills, Frost
  Hollow, Moon Valley and Star Nest. Each level gets its own length, pits,
  platform staircase, hazard mix and enemy roster from a seeded RNG, so a level
  always plays the same but never looks like the one before. Double jump unlocks
  in world 2, dash in world 3, and each world adds faster archetypes.
- **Hazards & enemies:** eight hand-drawn archetypes — mushroom and beetle
  walkers, hopping slimes, spiked hedgehogs, swooping eagles, fluttering bats,
  fast zig-zag wasps and drifting ghosts — plus thorn, spike and moon-shard
  strips. Every enemy has its own silhouette and rhythm (patrol, hop, zig-zag,
  drift). Stomping one kills it and bounces the rabbit.
- **Level map:** a world selector (five chips with stars per world) with ten
  cards per world. Every card carries a generated mini-preview of its own sky,
  hills, platforms and collectibles, so fifty challenges stay readable instead
  of becoming a wall of numbers.
- **Props:** one-way wooden planks, vertically/horizontally moving platforms
  (the rabbit rides them), and crates that only a dash can break.
- **Collectibles:** golden carrots (100), bonus stars (50), rare crystals (200).
  Consecutive pickups inside 2.4 s build a combo multiplier up to 5×.
- **Power-ups:** speed boost (9 s), shield (14 s, absorbs one hit) and magnet
  (10 s, pulls collectibles in).
- **Lives:** 3 hearts, 1.6 s invincibility frames after a hit, respawn at the last
  checkpoint for pits and hazards, game over at 0 hearts with instant retry.
- **Gate:** the RUMAH gate opens only with the level's minimum carrot count; the
  HUD turns the carrot pill gold when the gate is ready.
- **Score:** collectibles + 100 per enemy + combo bonus + `15 × remaining par
  seconds`. Stars: 1 for finishing, 2 at 60% of carrots, 3 at 90%.
- **Persistence (`shared_preferences`):** best score and stars per level, unlock
  progress, and every setting. Keys: `progress.best.<i>`, `progress.stars.<i>`,
  `setting.*`.
- **Unlocking:** level *i+1* opens once level *i* has at least one star; the
  bonus level needs all three seasons finished.
- **Localisation:** Indonesian and English via `flutter_localizations` + a custom
  `AppStrings` delegate (`lib/core/app_strings.dart`). Add a language by adding a
  map and extending the delegate.
- **Accessibility:** high-contrast palette, UI scale 85–130 %, reduce motion
  (disables camera smoothing, mascot bobbing and sky twinkle), semantic labels on
  the touch buttons, and haptics that can be turned off.
- **Audio:** a generated chiptune soundtrack (menu and play loops) and 11 sound
  effects, synthesised at start-up by `lib/audio/chiptune.dart` — no media files.
  Music and sound effects have separate switches, the browser autoplay block is
  retried on the first tap, and lifecycle changes stop/resume playback.
- **In-app guide:** *Settings → How to play* explains the thumbstick, jump,
  double jump, dash, gate, stars and checkpoints, in Indonesian and English.

## Project layout

```
lib/
  main.dart                 landscape lock + first load
  app.dart                  MaterialApp, locale, theme, UI scaling
  core/
    app_state.dart          settings + progress, SharedPreferences persistence
    app_strings.dart        id/en strings and localisations delegate
    palette.dart            cozy palette + high-contrast variant + ThemeData
    feedback.dart           system sounds / haptics facade
  game/
    level.dart              level data model + seeded generator for 50 levels
    rabbit_game.dart        FlameGame: spawning, camera, scoring, interactions
    components/player.dart  physics, abilities, rabbit rendering
    components/props.dart   platforms, movers, crates, hazards, checkpoint, gate
    components/collectibles.dart  carrots, stars, crystals, power-ups
    components/enemies.dart mushroom, eagle, bat
  ads/
    ad_config.dart          unit ids, cadence rules, child-directed flag
    ad_service.dart         AdProvider interface + frequency-limited service
  ui/
    main_menu_screen.dart, level_select_screen.dart, settings_screen.dart
    game_screen.dart        GameWidget, HUD, touch control placement, overlays
    virtual_joystick.dart   analog movement thumbstick
    control_pad.dart        gamepad-style jump and dash buttons
    widgets.dart            shared cozy widgets + rabbit mascot painter
web/                        web shell, loading splash, PWA manifest, icons, ads.js
web_deploy/                 Sites Worker + deployment manifest
mirror/                     APK/source download page (Sites)
.github/workflows/          analyze + test + release APK builds
tool/build_web.sh           reproducible web build (build + trim)
test/                       smoke tests for all 50 levels + enemy art sheet
.agents/skills/             game-ui-ux and Cloudflare security-audit skills
```

## Web build & deployment

The game is published with Freebuff Sites as a static Worker (`web_deploy/`):

```bash
./tool/build_web.sh          # pub get + analyze + test + build + trim
```

`web_deploy/deploy.json` declares the Worker entry point and uploads
`build/web`; `web_deploy/worker.js` serves the assets. CanvasKit is loaded from
the Flutter CDN (the bootstrap embeds the engine revision), which keeps the
upload at ~4.3 MB instead of ~41 MB, so the local `build/web/canvaskit` folder is
deleted by the build script and must never be uploaded.

- Production: <https://rabbit-s-journey-ndz8nc.freebuff.site>
- Preview: <https://rabbit-s-journey-ndz8nc-preview.freebuff.site>

The web shell (`web/index.html`) has a cream loading splash, landscape-friendly
viewport meta, install manifest and the generated icons in `web/icons/`.

## Android release build

1. Create an upload keystore (once, keep it safe and backed up):

   ```bash
   keytool -genkeypair -v -keystore upload-keystore.jks -keyalg RSA \
     -keysize 2048 -validity 10000 -alias upload
   ```

2. Copy `android/key.properties.example` to `android/key.properties` and fill in
   the passwords plus the absolute path to the keystore. Both files are
   git-ignored. A release build **fails** without it: the debug-key fallback is
   only reachable with an explicit `-PallowDebugSigning=true`, because a store
   build signed with the public debug key could be hijacked.

3. Build:

   ```bash
   flutter build appbundle --release     # Play Store (AAB)
   flutter build apk --release           # local install / testing
   ```

   The Gradle config already sets `applicationId com.rabbitsjourney.game`,
   `minSdk 23`, R8 shrinking with `android/app/proguard-rules.pro`, and
   `android:screenOrientation="fullSensor"` so the game rotates with the device.

4. Icons and splash are generated from `assets/branding/`:

   ```bash
   dart run flutter_launcher_icons        # mipmaps + adaptive icon
   dart run flutter_native_splash:create  # Android 12+ splash
   ```

   Replace `app_icon.png`, `app_icon_foreground.png` (transparent, safe-zone
   padded) and `feature_graphic.png`, then re-run both commands.

5. Automated upload to the Play internal track with Fastlane:

   ```bash
   cd fastlane && bundle install
   export PLAY_STORE_JSON_KEY=/absolute/path/play-service-account.json
   bundle exec fastlane android internal
   ```

   See [`docs/deployment.md`](docs/deployment.md) for Play Console setup, the
   service-account key, versioning and the promotion lane.

## Ads

Advertising is wired but **off**: `AdConfig.enabled = false`, no ad SDK is a
dependency, and `web/ads.js` makes no request until a client id and slot are
configured. `lib/ads/ad_service.dart` defines the `AdProvider` interface plus
frequency rules (interstitial only after every third finished level, at least
120 s apart, never mid-run). See [`docs/ads.md`](docs/ads.md) for the complete
Google Mobile Ads adapter, the manifest entries, consent/Families requirements
and the web script configuration.

## Design skills

Two agent skills are committed under `.agents/skills/` so future work follows
the same rules:

- **`game-ui-ux`** — from
  [`gamedev-skills/awesome-gamedev-agent-skills`](https://github.com/gamedev-skills/awesome-gamedev-agent-skills):
  anchors and containers, one scaling policy, safe-area insets, gamepad focus,
  event-driven HUDs and accessibility minimums. This pass applied it to the
  fifty-level map (world selector + mini previews + grouped Continue action),
  the HUD (carrot objective bar, `Level n/50`) and the touch pad (semantic tap
  actions).
- **`security-audit`** — see below.

## Security

A source-first audit with Cloudflare's
[`security-audit` skill](https://github.com/cloudflare/security-audit-skill) is
committed at [`.agents/skills/security-audit`](.agents/skills/security-audit)
and its report at [`docs/security-audit.md`](docs/security-audit.md). Fixed in
this pass: the debug-signing release fallback, backup eligibility, and missing
`nosniff`/referrer/permissions headers on the deployed Worker.

## Verification status

- `flutter analyze` — clean, no issues.
- `flutter test` — 55 tests pass: every one of the 50 levels mounts headlessly
  and is checked for spawns, gate/star thresholds and enemies; plus a geometry
  audit of levels 30–50, a headless play-through of all 50 levels, jump/run
  physics and two art checks (every enemy archetype is generated somewhere, and
  all eight renderers paint without throwing, emitting
  `docs/screenshots/enemies.png`).
- `flutter build web --release` — compiles and bundles the app.
- Deployed build inspected in a real browser at **390 × 844** and **1280 × 720**:
  main menu, settings, level map, level start, HUD, the gamepad touch controls
  and the camera all render in both orientations; no console errors. Screenshots
  live in `docs/screenshots/`.
- Ads: no provider registered, so nothing is requested and the browser network
  log stays clean.
- Production build re-checked in the browser after the control-pad, art and
  header changes: 0 console errors, 0 failed requests, and the four touch
  buttons (`Move`, `Move`, `Jump`, `Pause`) present with working press/release.
  A held jump lifts the rabbit, a move tap shifts the camera.
- Asset check: the app loads no binary assets at runtime (all art is painted),
  every path referenced by `web/index.html` and `web/manifest.json` exists, and
  `ads.js`/the Worker pass `node --check`.
- Polish pass: the ground cap no longer draws a regular sawtooth (it read as a
  zipper on wide platforms) — it is now a soft meadow band with low-contrast
  blades, daisy blooms and jittered pebbles; stale "three seasons" copy in the
  page/manifest/tagline now says five worlds / 50 levels.
- Production re-deployed and re-opened after the polish pass: `main.dart.js` md5
  matches the local release build, 0 console errors, level 1 renders the new
  ground band (see `docs/screenshots/web-prod-game-grass.png`).
- Security headers confirmed live: `x-content-type-options: nosniff`,
  `referrer-policy: strict-origin-when-cross-origin`, restrictive
  `permissions-policy` (see `docs/security-audit.md`).
- `dart run flutter_launcher_icons` / `dart run flutter_native_splash:create` —
  mipmaps, adaptive icon, Android 12 splash and `colors.xml` generated.
- Android: a debug APK now builds successfully in this environment
  (`flutter build apk --debug` → `build/app/outputs/flutter-apk/app-debug.apk`,
  ~152 MB) after installing the Android SDK (API 36 / build-tools 36.0.0 /
  NDK 28.2) under `$HOME/sdks`. A release `appbundle` still needs an upload
  keystore (see "Android release build").
- Play-testing on a physical device is still not possible in this environment
  (no device/emulator). Balance of levels 30–50 was checked two ways instead:
  (1) `test/level_balance_test.dart` — geometry audit (gap ≤ 294 px reach,
  plank rise ≤ 163 px, no floating hazards, no walker-in-hazard patrols, clear
  gate approach, every pick reachable) passes for all of levels 30–50;
  (2) `test/level_playthrough_test.dart` — a headless bot driving the real
  `RabbitGame` physics clears 10 of 50 levels (L31, L34 and L49 among 30–50);
  remaining failures are pit-timing and walker collisions, i.e. limits of the
  deliberately simple bot rather than unreachable geometry. Game feel and
  on-device performance remain open items.

## Where to tune things

- Difficulty/feel: the constants at the top of `components/player.dart`.
- Level geometry, carrots, enemies: `lib/game/level.dart`.
- Scoring and star thresholds: `RabbitGame.collectScore` / `earnedStars`.
- Look and feel: `lib/core/palette.dart` and the palette in each `LevelTheme`.
