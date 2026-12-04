#!/bin/sh
# Erzeugt AppIcon.icns aus icon.svg (qlmanage rendert, sips skaliert, iconutil packt).
set -eu
cd "$(dirname "$0")"
T=$(mktemp -d)
qlmanage -t -s 1024 -o "$T" icon.svg >/dev/null 2>&1
mkdir "$T/AppIcon.iconset"
for s in 16 32 128 256 512; do
  sips -z $s $s "$T/icon.svg.png" --out "$T/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$T/icon.svg.png" --out "$T/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$T/AppIcon.iconset" -o AppIcon.icns
rm -rf "$T"
echo "AppIcon.icns erzeugt"
