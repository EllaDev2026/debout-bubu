#!/bin/bash
# Lancé par Vercel : installe Flutter puis construit le site dans build/web.
set -e
F="${FLUTTER_DIR:-/tmp/flutter}"
[ -d "$F" ] || git clone --depth 1 -b 3.38.10 https://github.com/flutter/flutter.git "$F"
export PATH="$F/bin:$PATH" CI=true
git config --global --add safe.directory "$F"
flutter config --no-analytics --enable-web >/dev/null
flutter pub get
flutter build web --release --no-web-resources-cdn --pwa-strategy=none
