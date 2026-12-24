#!/usr/bin/env bash
# One-time setup: fetches dependencies and generates the schema code.
# Requirements: Flutter 3.50+ (Dart 3.14+). See README.md for Firebase setup.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"

echo "== 1/3 Shared schemas (shared/) =="
cd "$ROOT/shared"
dart pub get
dart run build_runner build --delete-conflicting-outputs

echo "== 2/3 Genkit server (server/) =="
cd "$ROOT/server"
dart pub get
dart run build_runner build --delete-conflicting-outputs

echo "== 3/3 Flutter app (app/) =="
cd "$ROOT/app"
flutter pub get

if [ ! -f "$ROOT/app/lib/firebase_options.dart" ]; then
  cat <<'NEXT'

Almost done. Connect the app to your own Firebase project:

  cd app
  flutterfire configure        # creates lib/firebase_options.dart

Then follow the "Firebase setup" section in README.md.
NEXT
fi
