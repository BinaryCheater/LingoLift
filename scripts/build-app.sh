#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_DIR="$ROOT_DIR/build/LingoLift.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

cd "$ROOT_DIR"
swift build -c debug --product LingoLift

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$ROOT_DIR/.build/debug/LingoLift" "$MACOS_DIR/LingoLift"
cp "$ROOT_DIR/Sources/LingoLiftApp/Resources/LingoLift.icns" "$RESOURCES_DIR/LingoLift.icns"
cp "$ROOT_DIR/Sources/LingoLiftApp/Resources/LingoLiftMenuBarTemplate.png" "$RESOURCES_DIR/LingoLiftMenuBarTemplate.png"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key>
  <string>LingoLift</string>
  <key>CFBundleIdentifier</key>
  <string>io.github.lingolift.LingoLift</string>
  <key>CFBundleName</key>
  <string>LingoLift</string>
  <key>CFBundleDisplayName</key>
  <string>LingoLift</string>
  <key>CFBundleIconFile</key>
  <string>LingoLift</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>0.1.0</string>
  <key>CFBundleVersion</key>
  <string>1</string>
  <key>LSMinimumSystemVersion</key>
  <string>14.0</string>
  <key>LSUIElement</key>
  <false/>
  <key>NSHumanReadableCopyright</key>
  <string>Copyright © 2026</string>
</dict>
</plist>
PLIST

chmod +x "$MACOS_DIR/LingoLift"
codesign --force --deep --sign - "$APP_DIR" >/dev/null
echo "$APP_DIR"
