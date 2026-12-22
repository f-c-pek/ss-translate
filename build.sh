#!/bin/bash
set -eu
cd "$(dirname "$0")"
name="Canlı Translate"
app="${BUILD_DIR:-.build}/$name.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/Info.plist"
xcrun swiftc -module-cache-path "${BUILD_DIR:-.build}/cache" -O -swift-version 5 -target "$(uname -m)-apple-macosx26.0" main.swift -o "$app/Contents/MacOS/$name"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "$app"
