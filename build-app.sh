#!/bin/bash
#
# build-app.sh — compile the SwiftPM executable and wrap it in a signed .app bundle.
#
# This repo is built with Command Line Tools only (no full Xcode on this machine),
# so we assemble the bundle by hand: copy the binary, write Info.plist (LSUIElement),
# and ad-hoc code-sign with the App Sandbox entitlement.
#
#   ./build-app.sh           build + bundle (debug)
#   ./build-app.sh release   build + bundle (release)
#   ./build-app.sh debug run launch the app after building
#
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
CONFIG="${1:-debug}"
ACTION="${2:-}"

APP_NAME="Stash"
BUNDLE_ID="com.hamiddesignstudio.stash"
VERSION="0.1.0"
BUILD="1"

echo "▶ Building Stash ($CONFIG)…"
swift build --package-path "$ROOT" -c "$CONFIG"

BIN_DIR="$(swift build --package-path "$ROOT" -c "$CONFIG" --show-bin-path)"
APP="$ROOT/build/$APP_NAME.app"
CONTENTS="$APP/Contents"

rm -rf "$APP"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp "$BIN_DIR/$APP_NAME" "$CONTENTS/MacOS/$APP_NAME"
[ -f "$ROOT/Stash.icns" ] && cp "$ROOT/Stash.icns" "$CONTENTS/Resources/Stash.icns"

cat > "$CONTENTS/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleName</key>            <string>$APP_NAME</string>
	<key>CFBundleDisplayName</key>     <string>$APP_NAME</string>
	<key>CFBundleIdentifier</key>      <string>$BUNDLE_ID</string>
	<key>CFBundleExecutable</key>      <string>$APP_NAME</string>
	<key>CFBundleIconFile</key>        <string>Stash</string>
	<key>CFBundlePackageType</key>     <string>APPL</string>
	<key>CFBundleShortVersionString</key> <string>$VERSION</string>
	<key>CFBundleVersion</key>         <string>$BUILD</string>
	<key>LSMinimumSystemVersion</key>  <string>14.0</string>
	<key>LSUIElement</key>             <true/>
	<key>NSHighResolutionCapable</key> <true/>
	<key>NSPrincipalClass</key>        <string>NSApplication</string>
	<key>NSHumanReadableCopyright</key><string>© 2026 Hamid Design Studio</string>
</dict>
</plist>
PLIST

echo "▶ Code-signing (ad-hoc, sandboxed)…"
codesign --force --sign - \
	--entitlements "$ROOT/Stash.entitlements" \
	--timestamp=none \
	"$APP"

echo "✔ Built $APP"

if [ "$ACTION" = "run" ]; then
	echo "▶ Launching…"
	killall "$APP_NAME" 2>/dev/null || true
	open "$APP"
fi
