#!/bin/bash
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
d="$stage/Mole Desk.app/Contents"
mkdir -p "$d/MacOS" "$d/Resources"
cat > "$d/Info.plist" <<'PL'
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Mole Desk</string>
<key>CFBundleExecutable</key><string>MoleDesk</string>
<key>CFBundleIdentifier</key><string>local.moledesk.desktop</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0.1</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleIconFile</key><string>Desk.icns</string>
</dict></plist>
PL
swiftc -parse-as-library Desk.swift -o "$d/MacOS/MoleDesk"
"$d/MacOS/MoleDesk" --icon
cp Desk.iconset/icon_128x128@2x.png Icon.png
iconutil -c icns Desk.iconset -o "$d/Resources/Desk.icns"
rm -r Desk.iconset
codesign --force --sign - "$stage/Mole Desk.app"
ditto "$stage/Mole Desk.app" "../Mole Desk.app"
xattr -cr "../Mole Desk.app"
codesign --verify --strict "../Mole Desk.app"
