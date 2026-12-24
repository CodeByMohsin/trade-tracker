#!/bin/bash
# Builds "Trading Journal.app" next to this script. Needs only the Swift command-line tools.
set -euo pipefail
cd "$(dirname "$0")"
APP="Trading Journal.app"
rm -rf "$APP" AppIcon.iconset AppIcon.icns
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# One app for both Apple Silicon and Intel Macs.
for ARCH in arm64 x86_64; do
  swiftc -O -target "$ARCH-apple-macos13.0" -o "build-$ARCH" main.swift -swift-version 5 -framework Cocoa -framework WebKit -framework UserNotifications
done
lipo -create build-arm64 build-x86_64 -output "$APP/Contents/MacOS/TradeTracker"
rm -f build-arm64 build-x86_64
cp Info.plist "$APP/Contents/Info.plist"

# App icon from icon.png (a 512x512 PNG).
mkdir AppIcon.iconset
for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out "AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) icon.png --out "AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf AppIcon.iconset

codesign --force --deep -s - "$APP"
echo "Built: $(pwd)/$APP"
