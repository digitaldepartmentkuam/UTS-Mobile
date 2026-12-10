#!/usr/bin/env bash
# Builds the Flutter web app on Vercel (the build image has no Flutter).
#
# Environment (Vercel project settings):
#   FLUTTER_VERSION  Flutter release tag to build with (default below, same as the mobile builds).
#   API_BASE_URL     Absolute https origin of THIS deployment, e.g. https://uts-app.example.com.
#                    All /api calls go to this origin and vercel.json proxies them to the UTS gateway,
#                    so the browser never makes a cross-origin call (the gateway CORS list does not
#                    contain our origin). Defaults to the deployment URL Vercel provides.
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.1}"
FLUTTER_DIR="${FLUTTER_DIR:-$HOME/flutter-$FLUTTER_VERSION}"

if [ -z "${API_BASE_URL:-}" ]; then
  if [ -n "${VERCEL_URL:-}" ]; then
    API_BASE_URL="https://${VERCEL_URL}"
  else
    echo "API_BASE_URL is not set and VERCEL_URL is empty" >&2
    exit 1
  fi
fi
case "$API_BASE_URL" in https://*) ;; *) echo "API_BASE_URL must start with https://" >&2; exit 1 ;; esac
API_BASE_URL="${API_BASE_URL%/}"

if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
fi
export PATH="$FLUTTER_DIR/bin:$PATH"
export FLUTTER_SUPPRESS_ANALYTICS=true CI=true

flutter config --no-analytics --enable-web >/dev/null
flutter pub get
flutter build web --release \
  --no-web-resources-cdn \
  --dart-define=API_BASE_URL="$API_BASE_URL" \
  --dart-define=APP_VERSION="$(sed -n 's/^version: *//p' pubspec.yaml | head -1)"
