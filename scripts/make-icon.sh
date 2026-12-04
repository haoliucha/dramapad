#!/bin/bash
# 生成 build/AppIcon.icns：用 CoreGraphics 绘制透明背景的 1024px 图标，再切成各尺寸。
# 设计源文件见 assets/AppIcon.svg（scripts/render-icon.swift 与它保持一致）。
set -euo pipefail
cd "$(dirname "$0")/.."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

BASE="$TMP/icon-1024.png"
swift scripts/render-icon.swift "$BASE" 1024

SET="$TMP/AppIcon.iconset"
mkdir -p "$SET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$BASE" --out "$SET/icon_${s}x${s}.png" >/dev/null
  d=$((s * 2))
  sips -z $d $d "$BASE" --out "$SET/icon_${s}x${s}@2x.png" >/dev/null
done

mkdir -p build
iconutil -c icns "$SET" -o build/AppIcon.icns
echo "✓ 已生成 build/AppIcon.icns"
