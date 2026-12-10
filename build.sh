#!/bin/sh
# Compila Insonnia.app in ~/Applications e la registra per l'avvio al login.
set -e
cd "$(dirname "$0")"
APP="$HOME/Applications/Insonnia.app"
mkdir -p "$APP/Contents/MacOS"
xcrun swiftc -O -parse-as-library -o "$APP/Contents/MacOS/Insonnia" Insonnia.swift
cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>it.nunziogianfelice.insonnia</string>
  <key>CFBundleName</key><string>Insonnia</string>
  <key>CFBundleExecutable</key><string>Insonnia</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force --sign - "$APP"

AGENT="$HOME/Library/LaunchAgents/it.nunziogianfelice.insonnia.plist"
cat > "$AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>Label</key><string>it.nunziogianfelice.insonnia</string>
  <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/Insonnia</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><false/>
</dict></plist>
EOF
# Rimuove l'agente con il vecchio identificativo, per non avviare l'app due volte.
launchctl bootout "gui/$(id -u)/io.nunzio.insonnia" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/io.nunzio.insonnia.plist"
launchctl bootout "gui/$(id -u)/it.nunziogianfelice.insonnia" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$AGENT"
echo "Insonnia avviata: icona a forma di tazza nella barra dei menu."
