#!/bin/sh
# Costruisce Insonnia.app universale (arm64 + x86_64) e il pacchetto Insonnia-<versione>.pkg.
#
# Uso: sh packaging/build-pkg.sh <versione> [cartella_output]
#
# Variabili opzionali per la firma (se assenti, l'app e il pacchetto non sono firmati):
#   APP_IDENTITY        "Developer ID Application: ..."  firma l'app
#   INSTALLER_IDENTITY  "Developer ID Installer: ..."    firma il pacchetto
set -eu

ROOT=$(cd "$(dirname "$0")/.." && pwd)
VERSION=${1:?versione mancante, es. 1.0.0}
OUT=${2:-dist}
MIN_MACOS=13.0
ID=it.nunziogianfelice.insonnia

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

PAYLOAD="$WORK/payload"
APP="$PAYLOAD/Applications/Insonnia.app"
mkdir -p "$APP/Contents/MacOS" "$WORK/bin" "$OUT"

cd "$ROOT"

# 1. Binario universale: una compilazione per architettura, poi unione con lipo.
xcrun swiftc -O -parse-as-library -target "arm64-apple-macos$MIN_MACOS" \
  -o "$WORK/bin/Insonnia-arm64" Insonnia.swift
xcrun swiftc -O -parse-as-library -target "x86_64-apple-macos$MIN_MACOS" \
  -o "$WORK/bin/Insonnia-x86_64" Insonnia.swift
lipo -create -output "$APP/Contents/MacOS/Insonnia" \
  "$WORK/bin/Insonnia-arm64" "$WORK/bin/Insonnia-x86_64"

ARCHS=$(lipo -archs "$APP/Contents/MacOS/Insonnia")
case "$ARCHS" in
  *arm64*x86_64*|*x86_64*arm64*) echo "Binario universale OK: $ARCHS" ;;
  *) echo "ERRORE: il binario non contiene entrambe le architetture ($ARCHS)" >&2; exit 1 ;;
esac

# 2. Info.plist con la versione del pacchetto.
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>$ID</string>
  <key>CFBundleName</key><string>Insonnia</string>
  <key>CFBundleExecutable</key><string>Insonnia</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF

# 3. Firma dell'app: Developer ID se disponibile, altrimenti ad-hoc.
if [ -n "${APP_IDENTITY:-}" ]; then
  codesign --force --options runtime --timestamp --sign "$APP_IDENTITY" "$APP"
else
  codesign --force --sign - "$APP"
fi
codesign --verify --verbose=2 "$APP"

# 4. Pacchetto componente. Il plist disattiva la rilocazione, così l'app
#    finisce sempre in /Applications e non sostituisce una copia altrove.
chmod +x packaging/scripts/postinstall
COMPONENT="$WORK/Insonnia-component.pkg"
pkgbuild --root "$PAYLOAD" \
  --component-plist packaging/component.plist \
  --identifier "$ID" \
  --version "$VERSION" \
  --install-location / \
  --scripts packaging/scripts \
  "$COMPONENT"

# 5. Firma del pacchetto, se disponibile.
FINAL="$OUT/Insonnia-$VERSION.pkg"
if [ -n "${INSTALLER_IDENTITY:-}" ]; then
  productsign --sign "$INSTALLER_IDENTITY" "$COMPONENT" "$FINAL"
else
  cp "$COMPONENT" "$FINAL"
fi

echo "Pacchetto creato: $FINAL"
