#!/bin/bash
# Compile Rebord.app dans build/
set -euo pipefail
cd "$(dirname "$0")"
APP=build/Rebord.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
xcrun swiftc -O -swift-version 5 -target "$(uname -m)-apple-macos13.0" \
  Sources/*.swift -o "$APP/Contents/MacOS/Rebord"
cp Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Compilé : $APP"
