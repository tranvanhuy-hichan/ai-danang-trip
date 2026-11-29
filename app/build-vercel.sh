#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if [[ -z "${VERCEL:-}" && -f .env.production ]]; then
  # Flutter đọc trực tiếp file cấu hình công khai khi build cục bộ.
  defines=(--dart-define-from-file=.env.production)
else
  : "${API_BASE_URL:?Set API_BASE_URL in the Vercel frontend project}"
  defines=(
    "--dart-define=API_BASE_URL=$API_BASE_URL"
    "--dart-define=GOOGLE_WEB_CLIENT_ID=${GOOGLE_WEB_CLIENT_ID:-}"
    "--dart-define=GOOGLE_IOS_CLIENT_ID=${GOOGLE_IOS_CLIENT_ID:-}"
    "--dart-define=AUTO_GUEST=${AUTO_GUEST:-false}"
    "--dart-define=DEMO_CHAT=${DEMO_CHAT:-false}"
    "--dart-define=CLOUDINARY_CLOUD_NAME=${CLOUDINARY_CLOUD_NAME:-r5egtdiu}"
    "--dart-define=SEED_DEMO_TRIP=${SEED_DEMO_TRIP:-false}"
  )
fi

if [[ -n "${FLUTTER_BIN:-}" ]]; then
  flutter_bin="$FLUTTER_BIN"
elif command -v flutter >/dev/null; then
  flutter_bin="$(command -v flutter)"
else
  sdk_dir="$(mktemp -d)"
  trap 'find "$sdk_dir" -depth -delete' EXIT
  git clone --depth 1 --branch 3.47.9 https://github.com/flutter/flutter.git "$sdk_dir/flutter"
  flutter_bin="$sdk_dir/flutter/bin/flutter"
fi

export FLUTTER_SUPPRESS_ANALYTICS=true
"$flutter_bin" pub get
"$flutter_bin" build web --release --no-web-resources-cdn "${defines[@]}"
