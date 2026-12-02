#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/Equinox.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"

echo "Building EquinoxApp (release)..."
cd "$ROOT_DIR"
CLANG_MODULE_CACHE_PATH=/tmp/equinox-clang-cache swift build \
    -c release \
    --disable-sandbox \
    --cache-path /tmp/equinox-swiftpm-cache \
    --scratch-path /tmp/equinox-build-release

BIN_PATH="/tmp/equinox-build-release/release/EquinoxApp"
if [ ! -f "$BIN_PATH" ]; then
    BIN_PATH="$(find /tmp/equinox-build-release -type f -name EquinoxApp -perm +111 | head -n 1)"
fi

rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$CONTENTS_DIR/Resources"
cp "$BIN_PATH" "$MACOS_DIR/Equinox"
if [ -f "$ROOT_DIR/Resources/AppIcon.icns" ]; then
    cp "$ROOT_DIR/Resources/AppIcon.icns" "$CONTENTS_DIR/Resources/AppIcon.icns"
fi

cat > "$CONTENTS_DIR/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>Equinox</string>
    <key>CFBundleIdentifier</key>
    <string>com.equinox.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Equinox</string>
    <key>CFBundleDisplayName</key>
    <string>Equinox</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.2</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAudioCaptureUsageDescription</key>
    <string>Equinox requires System Audio Recording permission to capture and equalize system-wide macOS audio in real time.</string>
</dict>
</plist>
EOF

echo "Code signing $APP_BUNDLE (ad-hoc)..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Done! App bundle created at: $APP_BUNDLE"
echo "Run with: open \"$APP_BUNDLE\""
