#!/bin/bash
# 编译并打包成 build/DramaPad.app（显示名「剧控」），ad-hoc 签名。
#   UNIVERSAL=1  同时编译 Apple 芯片和 Intel（发布用）
#   VERSION=x.y.z  写入 Info.plist 的版本号（默认沿用 Resources/Info.plist）
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${UNIVERSAL:-0}" = "1" ]; then
  swift build -c release --arch arm64 --arch x86_64
  BIN=".build/apple/Products/Release/DramaPad"
else
  swift build -c release
  BIN=".build/release/DramaPad"
fi

APP="build/DramaPad.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/DramaPad"
cp Resources/Info.plist "$APP/Contents/Info.plist"

if [ -n "${VERSION:-}" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${BUILD_NUMBER:-1}" "$APP/Contents/Info.plist"
fi

if [ ! -f build/AppIcon.icns ]; then
  scripts/make-icon.sh
fi
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# ad-hoc 签名：没有 Developer ID，暂不公证。用户首次打开需在「隐私与安全性」里放行。
# 每次重新编译后签名会变，系统可能要求重新勾选「辅助功能」权限。
codesign --force --sign - --identifier com.hidawnllc.dramapad "$APP"

echo "✓ 已生成 $APP"
