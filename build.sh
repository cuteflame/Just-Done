#!/bin/bash
# Build TodoList.app (native macOS SwiftUI app)
set -euo pipefail
cd "$(dirname "$0")"

SDK="$(xcrun --show-sdk-path)"
TARGET="arm64-apple-macosx14.0"
OUT="build"
APP="Just Done.app"
EXE="JustDone"

echo "== Cleaning =="
rm -rf "$OUT"
mkdir -p "$OUT/$APP/Contents/MacOS" "$OUT/$APP/Contents/Resources"

echo "== Compiling =="
swiftc -O \
  -parse-as-library \
  -swift-version 5 \
  -target "$TARGET" \
  -sdk "$SDK" \
  Sources/*.swift Sources/Views/*.swift \
  -o "$OUT/$APP/Contents/MacOS/$EXE"

echo "== Bundling =="
cp Info.plist "$OUT/$APP/Contents/Info.plist"

# Embed the app icon (if generated via ./make-icon.sh).
if [ -f AppIcon.icns ]; then
  cp AppIcon.icns "$OUT/$APP/Contents/Resources/AppIcon.icns"
  echo "  embedded AppIcon.icns"
fi

echo "== Code signing (ad-hoc) =="
codesign --force --deep --sign - "$OUT/$APP"

echo "== Done =="
echo "App bundle: $(pwd)/$OUT/$APP"
