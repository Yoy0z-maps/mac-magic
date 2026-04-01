#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="MacMagic"
BUNDLE="$SCRIPT_DIR/$APP_NAME.app"

echo "▶ Building $APP_NAME (Release)..."
swift build -c release 2>&1

BINARY=".build/release/$APP_NAME"
if [ ! -f "$BINARY" ]; then
    echo "❌ Build failed: binary not found at $BINARY"
    exit 1
fi

echo "▶ Creating app bundle..."
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS"
mkdir -p "$BUNDLE/Contents/Resources"

cp "$BINARY" "$BUNDLE/Contents/MacOS/$APP_NAME"

cat > "$BUNDLE/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>MacMagic</string>
    <key>CFBundleDisplayName</key>
    <string>Mac Magic</string>
    <key>CFBundleIdentifier</key>
    <string>com.macmagic.macos</string>
    <key>CFBundleVersion</key>
    <string>1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleExecutable</key>
    <string>MacMagic</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <!-- 메뉴바 전용 앱 — Dock 아이콘 없음 -->
    <key>LSUIElement</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <!-- 마이크 권한 (박수 감지) -->
    <key>NSMicrophoneUsageDescription</key>
    <string>박수 소리를 감지하여 앱 배치를 트리거합니다.</string>
    <!-- 다른 앱 제어 권한 (창 배치) -->
    <key>NSAppleEventsUsageDescription</key>
    <string>창 위치 및 크기를 조정하기 위해 다른 앱을 제어합니다.</string>
</dict>
</plist>
PLIST

echo "▶ Signing (ad-hoc)..."
codesign --force -s - "$BUNDLE"

echo ""
echo "✅  $APP_NAME.app 빌드 완료"
echo ""
echo "실행:          open '$BUNDLE'"
echo "Applications 설치:"
echo "  cp -r '$BUNDLE' /Applications/"
echo "  open /Applications/$APP_NAME.app"
