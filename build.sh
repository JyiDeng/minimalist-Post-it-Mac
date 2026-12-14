#!/bin/sh
set -eu
cd "$(dirname "$0")"
dir=桌上便签.app/Contents
mkdir -p "$dir/MacOS"
mkdir -p "$dir/Resources"
cp routine.png "$dir/Resources/"
cat > "$dir/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>PinNote</string>
<key>CFBundleIdentifier</key><string>io.github.JyiDeng.MinimalistPostIt</string>
<key>CFBundleName</key><string>桌上便签</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
xcrun clang -arch arm64 -arch x86_64 -mmacosx-version-min=11.0 -Os -fobjc-arc -framework Cocoa main.m -o "$dir/MacOS/PinNote"
strip -x "$dir/MacOS/PinNote"
codesign --force -s - 桌上便签.app
