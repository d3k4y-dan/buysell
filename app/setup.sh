#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
flutter create --platforms=android,ios,macos --org com.buysell --project-name buysell .
python3 tool/configure.py
flutter pub get
echo "Ready. Start the backend, then: flutter run -d macos   (or -d <iphone-or-android-device>)"
