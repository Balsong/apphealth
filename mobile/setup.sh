#!/usr/bin/env bash
# FORMA — one-shot Flutter setup script
# Run: bash setup.sh
set -e

FLUTTER_VERSION="3.32.2"
FLUTTER_URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip"
FLUTTER_DIR="$HOME/flutter"
MOBILE_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "── 1/7  Check Flutter SDK ──────────────────────────────"
if [ -f "$FLUTTER_DIR/bin/flutter" ]; then
  echo "Flutter already installed at $FLUTTER_DIR"
else
  echo "Downloading Flutter $FLUTTER_VERSION for Apple Silicon..."
  curl -L "$FLUTTER_URL" -o /tmp/flutter.zip
  echo "Extracting..."
  unzip -q /tmp/flutter.zip -d "$HOME"
  rm /tmp/flutter.zip
  echo "Flutter installed to $FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"

echo ""
echo "── 2/7  flutter create . ───────────────────────────────"
cd "$MOBILE_DIR"
flutter create . --project-name forma --org com.forma --platforms android,ios 2>&1

echo ""
echo "── 3/7  flutter pub get ────────────────────────────────"
flutter pub get 2>&1

echo ""
echo "── 4/7  Camera permissions — Android ───────────────────"
MANIFEST="$MOBILE_DIR/android/app/src/main/AndroidManifest.xml"
if ! grep -q "CAMERA" "$MANIFEST"; then
  sed -i '' 's|<manifest|<manifest\n    <!-- Permissions -->\n    <uses-permission android:name="android.permission.CAMERA" />|' "$MANIFEST"
  echo "Added CAMERA permission to AndroidManifest.xml"
else
  echo "CAMERA permission already present"
fi

echo ""
echo "── 5/7  Camera permission — iOS ────────────────────────"
PLIST="$MOBILE_DIR/ios/Runner/Info.plist"
if ! grep -q "NSCameraUsageDescription" "$PLIST"; then
  sed -i '' 's|</dict>|  <key>NSCameraUsageDescription</key>\n  <string>FORMA uses camera to track exercise form. Video never leaves your device.</string>\n</dict>|' "$PLIST"
  echo "Added NSCameraUsageDescription to Info.plist"
else
  echo "NSCameraUsageDescription already present"
fi

echo ""
echo "── 6/7  Generate app icons ─────────────────────────────"
dart run flutter_launcher_icons 2>&1 || echo "Icon generation failed — check assets/icon/icon.png exists"

echo ""
echo "── 7/7  Generate splash screens ───────────────────────"
dart run flutter_native_splash:create 2>&1 || echo "Splash generation failed"

echo ""
echo "── +    Drift code generation ──────────────────────────"
dart run build_runner build --delete-conflicting-outputs 2>&1

echo ""
echo "══════════════════════════════════════════════════════════"
echo "  Setup complete!"
echo ""
echo "  Add Flutter to your shell permanently:"
echo "  echo 'export PATH=\"\$HOME/flutter/bin:\$PATH\"' >> ~/.zshrc"
echo "  source ~/.zshrc"
echo ""
echo "  To run the app:"
echo "  flutter devices            # list available devices"
echo "  flutter run                # run on first device"
echo "══════════════════════════════════════════════════════════"
