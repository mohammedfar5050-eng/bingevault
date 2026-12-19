#!/usr/bin/env bash
# Builds the signed release APK with the API address baked in.
# Usage: scripts/build_release.sh https://bingevault-api.onrender.com
set -euo pipefail
API_URL="${1:-http://10.0.2.2:4000}"
cd "$(dirname "$0")/../mobile"
flutter pub get
flutter test
flutter build apk --release --dart-define=API_BASE_URL="$API_URL"
echo "APK: mobile/build/app/outputs/flutter-apk/app-release.apk (API: $API_URL)"
