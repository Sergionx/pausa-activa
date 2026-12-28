#!/bin/bash
# Compila e instala Pausa Activa en este Mac (macOS 13 o posterior).
set -e
cd "$(dirname "$0")"

if ! xcrun --find swiftc >/dev/null 2>&1; then
  echo "Faltan las herramientas de desarrollo de Apple."
  echo "Se abrirá el instalador: acéptalo y, cuando termine, vuelve a abrir este archivo."
  xcode-select --install || true
  exit 1
fi

APP="Pausa Activa.app"
BUILD="build"
rm -rf "$BUILD" && mkdir -p "$BUILD/$APP/Contents/MacOS" "$BUILD/$APP/Contents/Resources"

# El chip real, aunque el instalador se abra con Rosetta
ARCH=x86_64
[ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = "1" ] && ARCH=arm64

echo "Compilando…"
xcrun swiftc -O -parse-as-library \
  -target "$ARCH-apple-macos13.0" \
  Sources/*.swift \
  -o "$BUILD/$APP/Contents/MacOS/PausaActiva"

cp Info.plist "$BUILD/$APP/Contents/Info.plist"

echo "Creando el ícono…"
ICONSET="$BUILD/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s icon.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) icon.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$BUILD/$APP/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$BUILD/$APP" >/dev/null 2>&1 || true

DEST="/Applications"
[ -w "$DEST" ] || DEST="$HOME/Applications"
mkdir -p "$DEST"
pkill -x PausaActiva 2>/dev/null || true
rm -rf "$DEST/$APP"
cp -R "$BUILD/$APP" "$DEST/"

echo "Listo: instalada en $DEST/$APP"
open "$DEST/$APP"
