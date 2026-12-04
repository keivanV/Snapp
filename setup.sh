#!/usr/bin/env bash
# Safaro – one-shot project bootstrap (Linux / macOS)
set -e

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK not found. Install it from https://docs.flutter.dev/get-started/install"
  exit 1
fi

# 1. Generate android/ios/web/... platform folders (keeps lib/ and pubspec.yaml)
flutter create --project-name safaro --org com.example --platforms=android,ios,web .

# 2. Make sure the Android app can reach the network (maps, routing, search)
MANIFEST=android/app/src/main/AndroidManifest.xml
if [ -f "$MANIFEST" ] && ! grep -q "android.permission.INTERNET" "$MANIFEST"; then
  sed -i.bak 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <application|' "$MANIFEST"
  rm -f "$MANIFEST.bak"
  echo "Added INTERNET permission to AndroidManifest.xml"
fi

# 2b. Location permissions (Android + iOS)
if [ -f "$MANIFEST" ] && ! grep -q "ACCESS_FINE_LOCATION" "$MANIFEST"; then
  sed -i.bak 's|<application|<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>\n    <application|' "$MANIFEST"
  rm -f "$MANIFEST.bak"
  echo "Added location permissions to AndroidManifest.xml"
fi
PLIST=ios/Runner/Info.plist
if [ -f "$PLIST" ] && ! grep -q "NSLocationWhenInUseUsageDescription" "$PLIST"; then
  perl -0pi -e 's|</dict>\s*</plist>|\t<key>NSLocationWhenInUseUsageDescription</key>\n\t<string>Safaro uses your location to set the pickup point.</string>\n</dict>\n</plist>|' "$PLIST"
  echo "Added location usage description to Info.plist"
fi

# 3. Dependencies
flutter pub get

echo
echo "Done. Run the app with:  flutter run"
echo "Run the unit tests with: flutter test"
