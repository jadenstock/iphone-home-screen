#!/bin/sh
set -eu
cd "$(dirname "$0")"
bundle=build/LayoutDrag.app
mkdir -p "$bundle/Contents/MacOS"
cat > "$bundle/Contents/Info.plist" <<'PLIST'
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>LayoutDrag</string>
<key>CFBundleIdentifier</key><string>local.homescreen.LayoutDrag</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
xcrun swiftc -sdk "${SDKROOT:-$(xcrun --show-sdk-path)}" LayoutDrag.swift -module-cache-path build/cache -o "$bundle/Contents/MacOS/LayoutDrag"
codesign --force --sign - "$bundle"
codesign --verify "$bundle"
