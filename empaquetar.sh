#!/bin/bash
# Compila la app para cualquier Mac y crea en dist/ el zip de las actualizaciones y el .dmg.
set -euo pipefail
cd "$(dirname "$0")"
APP="dist/Pausa Activa.app"
rm -rf dist && mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" dist/AppIcon.iconset

for a in arm64 x86_64; do
  xcrun swiftc -O -swift-version 5 -parse-as-library -target "$a-apple-macos13.0" Sources/*.swift -o "dist/$a"
done
lipo -create dist/arm64 dist/x86_64 -output "$APP/Contents/MacOS/PausaActiva"
cp Info.plist "$APP/Contents/"

for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out "dist/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) icon.png --out "dist/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns dist/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"

ditto -c -k --keepParent "$APP" dist/PausaActiva.zip

mkdir dist/dmg
cp -R "$APP" dist/dmg/
ln -s /Applications dist/dmg/Aplicaciones
for i in 1 2 3; do
  hdiutil create -volname "Pausa Activa" -srcfolder dist/dmg -ov -format UDZO dist/PausaActiva.dmg && break
  [ $i -eq 3 ] && exit 1
  sleep 5
done
