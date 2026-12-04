#!/bin/bash
# 编译并打包成 build/DramaPad.app（显示名「剧控」），ad-hoc 签名。
#   UNIVERSAL=1  同时编译 Apple 芯片和 Intel（发布用）
#   VERSION=x.y.z  写入 Info.plist 的版本号（默认沿用 Resources/Info.plist）
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${UNIVERSAL:-0}" = "1" ]; then
  # 分别编译两种架构再用 lipo 合并（比 --arch a --arch b 走的 xcbuild 路径稳定）
  swift build -c release --triple arm64-apple-macosx15.0
  swift build -c release --triple x86_64-apple-macosx15.0
  mkdir -p .build/universal
  lipo -create .build/arm64-apple-macosx/release/DramaPad .build/x86_64-apple-macosx/release/DramaPad \
    -output .build/universal/DramaPad
  BIN=".build/universal/DramaPad"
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
