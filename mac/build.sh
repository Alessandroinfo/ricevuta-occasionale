#!/usr/bin/env bash
# Crea "Ricevuta Occasionale.app" e la aggiunge al Dock.
#   mac/build.sh [cartella di destinazione]   (default: ~/Applications)
# L'app funziona offline: contiene un unico index.html autonomo e lo apre in Chrome (modalità app).
# Rilanciare questo script dopo ogni modifica al codice.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
DEST="${1:-$HOME/Applications}"
mkdir -p "$DEST"
DEST="$(cd "$DEST" && pwd)"
APP="$DEST/Ricevuta Occasionale.app"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cd "$ROOT"
[ -d node_modules ] || npm ci
npx vite build --base ./ --outDir "$TMP/build" --emptyOutDir --logLevel warn
node "$HERE/inline.mjs" "$TMP/build" "$TMP/index.html"

mkdir -p "$TMP/icon.iconset"
swift "$HERE/icon.swift" "$ROOT/public/favicon.svg" "$TMP/base.png" 1024
for s in 16 32 128 256 512; do
  sips -z $s $s "$TMP/base.png" --out "$TMP/icon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$TMP/base.png" --out "$TMP/icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$TMP/icon.iconset" -o "$TMP/applet.icns"

rm -rf "$APP"

osacompile -o "$APP" "$HERE/launcher.applescript"
mkdir -p "$APP/Contents/Resources/app"
cp "$TMP/index.html" "$APP/Contents/Resources/app/index.html"
cp "$TMP/applet.icns" "$APP/Contents/Resources/applet.icns"
rm -f "$APP/Contents/Resources/Assets.car"
PL="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Delete :CFBundleIconName" "$PL" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier it.ricevuta-occasionale.app" "$PL" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string it.ricevuta-occasionale.app" "$PL"
codesign --force --deep -s - "$APP" 2>/dev/null
touch "$APP"
echo "✔ App creata: $APP"

# Dock: se c'è già un'icona che punta a un'altra copia dell'app, la sostituisce.
URL="file://${APP// /%20}/"
DOCK="$TMP/dock.plist"
defaults export com.apple.dock "$DOCK"
removed=0 i=0
while u="$(/usr/libexec/PlistBuddy -c "Print :persistent-apps:$i:tile-data:file-data:_CFURLString" "$DOCK" 2>/dev/null)"; do
  if [[ "$u" == *Ricevuta%20Occasionale.app* && "$u" != "$URL" ]]; then
    /usr/libexec/PlistBuddy -c "Delete :persistent-apps:$i" "$DOCK"; removed=1
  else
    i=$((i+1))
  fi
done
[ "$removed" = 1 ] && defaults import com.apple.dock "$DOCK"

if defaults read com.apple.dock persistent-apps | grep -qF "$URL"; then
  echo "✔ Già presente nel Dock"
else
  defaults write com.apple.dock persistent-apps -array-add \
    "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file://${APP// /%20}/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict></dict>"
  killall Dock
  echo "✔ Aggiunta al Dock"
fi
