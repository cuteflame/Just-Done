#!/bin/bash
# Generate AppIcon.icns from AppIcon.png (or the default drawn icon).
set -euo pipefail
cd "$(dirname "$0")"

# If no AppIcon.png yet, render the default one (Peter Pan mascot on a green tile).
if [ ! -f AppIcon.png ]; then
    echo "== rendering default icon =="
    swiftc -parse-as-library -swift-version 5 \
      Sources/Views/Mascot.swift MakeIcon.swift -o /tmp/todolist-makeicon 2>/dev/null || \
      swiftc -swift-version 5 Sources/Views/Mascot.swift MakeIcon.swift -o /tmp/todolist-makeicon
    /tmp/todolist-makeicon
fi

echo "== building .icns =="
rm -rf AppIcon.iconset && mkdir -p AppIcon.iconset
sips -z 16 16    AppIcon.png --out AppIcon.iconset/icon_16x16.png      >/dev/null
sips -z 32 32    AppIcon.png --out AppIcon.iconset/icon_16x16@2x.png   >/dev/null
sips -z 32 32    AppIcon.png --out AppIcon.iconset/icon_32x32.png      >/dev/null
sips -z 64 64    AppIcon.png --out AppIcon.iconset/icon_32x32@2x.png   >/dev/null
sips -z 128 128  AppIcon.png --out AppIcon.iconset/icon_128x128.png    >/dev/null
sips -z 256 256  AppIcon.png --out AppIcon.iconset/icon_128x128@2x.png >/dev/null
sips -z 256 256  AppIcon.png --out AppIcon.iconset/icon_256x256.png    >/dev/null
sips -z 512 512  AppIcon.png --out AppIcon.iconset/icon_256x256@2x.png >/dev/null
sips -z 512 512  AppIcon.png --out AppIcon.iconset/icon_512x512.png    >/dev/null
sips -z 1024 1024 AppIcon.png --out AppIcon.iconset/icon_512x512@2x.png >/dev/null
iconutil -c icns AppIcon.iconset -o AppIcon.icns
rm -rf AppIcon.iconset
echo "wrote AppIcon.icns"
