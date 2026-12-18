#!/usr/bin/env bash
# Builds the Flutter web app and refreshes the committed static bundle in public/
# (that folder is what gets published).
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release
rm -rf public
cp -R build/web public
