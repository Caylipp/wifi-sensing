#!/bin/sh
# Baut die Menüleisten-App: mac/build/WLAN-Sensing.app (ohne Xcode-Projekt, nur swiftc).
set -eu
cd "$(dirname "$0")"
APP=build/WLAN-Sensing.app
rm -rf build && mkdir -p "$APP/Contents/MacOS"
swiftc -O -parse-as-library -target "$(uname -m)-apple-macos14.0" ../shared/Sensing.swift Monitor.swift App.swift -o "$APP/Contents/MacOS/WLANSensing"
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign -s - --force "$APP" 2>&1 | tail -1
echo "Fertig: $(pwd)/$APP"
