# Security audit — Rabbit's Journey

Date: 2026-11-27 · Scope: whole repository (Dart app, web shell, deployment
worker, Android build config, docs) · Result: **4 findings fixed, 3 residual
risks accepted, 0 open code errors**.

## Method

The audit used Cloudflare's
[`security-audit` skill](https://github.com/cloudflare/security-audit-skill)
(MIT), installed in this repository at `.agents/skills/security-audit/`.
Reinstall or update with:

```bash
npx skills add github.com/cloudflare/security-audit-skill --skill security-audit
```

The skill's full harness mode assumes an OS-enforced sandbox and an output
directory outside the target. Neither is available here, so this pass followed
its guidance mode: source-first review of every trust boundary, deterministic
coverage over the surfaces below, and conservative severity. No target code was
executed against live services and nothing was probed.

### Coverage

| Surface | Files | Boundary |
| --- | --- | --- |
| Game runtime | `lib/**` (physics, input, ads facade) | device local, no network, no accounts |
| Persistence | `lib/core/app_state.dart` | local `shared_preferences` only |
| Web shell | `web/index.html`, `web/ads.js` | browser origin, third-party ad script |
| Deployment | `web_deploy/worker.js`, `web_deploy/deploy.json` | public static hosting |
| Android packaging | `android/**`, `fastlane/**` | release signing, backups, permissions |
| Secrets | whole repo + git ignore rules | repo contents |

### What is not in scope (nothing to attack)

There is no server code of our own, no authentication, no database, no user
input that reaches a backend, no file uploads, no deserialisation of untrusted
data, and no custom URL scheme or IPC surface. The worker only forwards requests
to static assets, and all routing is client-side.

## Findings

### F1 — Release build could be signed with the public debug key (medium, fixed)

`android/app/build.gradle.kts` fell back to `signingConfigs.debug` whenever
`android/key.properties` was missing. A store build produced that way is signed
with a publicly known key, which lets anyone forge an update for
`com.rabbitsjourney.game` — a supply-chain takeover of every installer.

Fix: a `doFirst` guard on every `*Release*` task now aborts the build unless
`key.properties` exists or the caller explicitly passes
`-PallowDebugSigning=true` / `ALLOW_DEBUG_SIGNING=true`. The opt-in path still
logs a warning. `README.md` and `docs/deployment.md` were updated.

### F2 — App data was backup-eligible (low, fixed)

`android:allowBackup` defaulted to `true`, so the progress/preferences database
could be pulled off an unlocked device through `adb backup` or cloud backup.
Nothing secret is stored, but the data is user state and the app has no reason
to export it.

Fix: `android:allowBackup="false"` and `android:usesCleartextTraffic="false"` in
`AndroidManifest.xml`. The app uses no HTTP at all; the explicit cleartext flag
keeps any future SDK from silently downgrading to plaintext.

### F3 — Static responses had no defensive headers (low, fixed)

`web_deploy/worker.js` returned assets untouched, so browsers would sniff
content types and send full referrers to third parties.

Fix: the worker now stamps `X-Content-Type-Options: nosniff`,
`Referrer-Policy: strict-origin-when-cross-origin` and a restrictive
`Permissions-Policy` (no geolocation, microphone or camera) on every response,
while preserving status and body.

### F4 — Ad surface was undefined (informational, fixed by design)

An ad SDK or third-party script inside a game origin is the largest realistic
attack surface for this app, and nothing in the repository constrained it.

Fix: ads are off by default and abstracted. `AdConfig.enabled = false`, no ad
SDK is a dependency, and `web/ads.js` makes no request unless a client id, slot
and `enabled: true` are configured. `docs/ads.md` documents the consent,
child-directed and interstitial-cadence requirements. The worker response
headers above also apply to any future banner.

## Accepted risks

| Risk | Why accepted |
| --- | --- |
| No Content-Security-Policy on the web build | CanvasKit is fetched from `gstatic` and evaluated at runtime; a CSP strict enough to matter breaks the renderer. The shell loads only our own bundle plus the optional ad script. Revisit if the app ever renders user content. |
| No `X-Frame-Options` / `frame-ancestors` | The game is deliberately embeddable in the editor preview panel; clickjacking has no meaningful impact (no accounts, no purchases, no destructive actions). |
| Test ad unit ids in `ad_config.dart` | Kept on purpose so integration can be tested before real units exist. They are inert while `enabled = false` and documented as non-production. |

## Rejected candidates

- *"Release builds can be debug-signed"* as a standalone finding before F1 —
  merged into F1; the impact is supply-chain, not local.
- *"No certificate pinning"* — the app makes no requests of its own.
- *"No obfuscation / symbols shipped"* — `flutter build web` output is trimmed
  of `*.symbols` and `*.map` before upload; obfuscation is not a boundary.
- *"Local storage is readable by the user"* — same principal; no confidentiality
  boundary is crossed.
- *"Service worker could cache poisoned assets"* — the service worker is removed
  from the build (`--pwa-strategy none`).

## Verification of the fixes

- `flutter analyze` and `flutter test` still pass after the manifest/ads/control
  changes.
- `web_deploy/worker.js` responds with the new headers after deployment
  (`curl -sI`).
- The Gradle guard could **not** be executed here: this environment has no
  Android SDK, so `flutter build appbundle` stops before Gradle runs. Treat the
  guard as reviewed-but-unexecuted until a real Android build is run.

## Re-auditing later

1. Load the skill: `.agents/skills/security-audit/SKILL.md`.
2. Work through `RECONNAISSANCE.md` → `HUNTING.md` → `VALIDATION-AND-REPORTING.md`
   for the changed surfaces; use the domain companions (`CLIENT-SIDE.md`,
   `DESKTOP-MOBILE-AND-LOCAL-IPC.md`, `CLOUD-AND-DEPLOYMENT.md`,
   `SUPPLY-CHAIN-AND-RELEASE.md`).
3. Validate `findings.json` with `validate-findings.cjs` and the coverage ledger
   with `validate-coverage-ledger.cjs` when running the full harness.
