#!/bin/bash
# 把 build/DramaPad.app 打包成 build/DramaPad-<版本>.dmg（带「应用程序」快捷方式），并输出 sha256。
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/DramaPad.app"
[ -d "$APP" ] || { echo "先运行 scripts/build-app.sh"; exit 1; }
VER=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$APP/Contents/Info.plist")
DMG="build/DramaPad-$VER.dmg"

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

rm -f "$DMG"
hdiutil create -volname "剧控 DramaPad" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
shasum -a 256 "$DMG" | tee "$DMG.sha256"
echo "✓ 已生成 $DMG"
