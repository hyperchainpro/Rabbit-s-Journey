#!/usr/bin/env bash
# Builds the Flutter web release and trims it to the deployable subset.
#
#   ./tool/build_web.sh
#
# Output: build/web (uploads with web_deploy/deploy.json).
set -euo pipefail
cd "$(dirname "$0")/.."

flutter pub get
flutter analyze
flutter test

rm -rf build/web
flutter build web --release --base-href / --pwa-strategy none

# CanvasKit is loaded at runtime from the Flutter CDN, because
# flutter_bootstrap.js embeds the engine revision; shipping the local renderer
# bundle would add ~37 MB. The rest of the trimming drops debug symbol files,
# source maps and the (unused) service worker so only public build output is
# uploaded.
rm -rf build/web/canvaskit
find build/web \( -name '*.symbols' -o -name '*.map' \
  -o -name 'flutter_service_worker.js' \) -delete
find build/web -name '.*' -delete

echo "Web build ready in build/web:"
du -sh build/web
find build/web -type f | wc -l
