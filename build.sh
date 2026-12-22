#!/bin/sh
set -eu
cd "$(dirname "$0")"

app=Snowfall.app
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/Info.plist"
swiftc -O Sources/*.swift -o "$app/Contents/MacOS/Snowfall"
codesign --force --sign - "$app"
echo "Built $PWD/$app"
