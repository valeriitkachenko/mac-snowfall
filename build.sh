#!/bin/sh
# Builds Snowfall.app next to this script.
set -e
cd "$(dirname "$0")"

APP=Snowfall.app
mkdir -p "$APP/Contents/MacOS"
swiftc -O main.swift Snow.swift Pile.swift WindowSnow.swift Sweeper.swift AnimalArt.swift WindowTracker.swift Settings.swift Panel.swift -o "$APP/Contents/MacOS/Snowfall"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>Snowfall</string>
    <key>CFBundleIdentifier</key><string>local.snowfall</string>
    <key>CFBundleName</key><string>Snowfall</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Built $PWD/$APP"
