#!/bin/zsh
# Optional: LANG_ARGS="-AppleLanguages (en) -AppleLocale en_US" ./render.sh out
# Baut die App, rendert alle Widgets als PNG und kopiert sie nach $1
set -e
D=${SIM:-7BE66E1E-47D5-46D0-AA9E-7B15B7722051}
OUT=${1:-snapshots}
cd "$(dirname "$0")"
xcodegen generate -q
python3 -I tools/build_strings.py >/dev/null
xcodebuild -project Kachel.xcodeproj -scheme Kachel -destination "platform=iOS Simulator,id=$D" -derivedDataPath build CODE_SIGN_IDENTITY=- build 2>&1 | grep -E "error:|BUILD (SUCCEEDED|FAILED)" | sort -u
xcrun simctl install $D build/Build/Products/Debug-iphonesimulator/Kachel.app
C=$(xcrun simctl get_app_container $D dev.sandbox-studios.kachel data)
rm -f "$C"/Documents/sheet*(N)
xcrun simctl terminate $D dev.sandbox-studios.kachel 2>/dev/null || true
xcrun simctl launch $D dev.sandbox-studios.kachel -renderSnapshots ${=LANG_ARGS} ${STORE:+-renderStore} >/dev/null
for i in {1..30}; do [[ -f "$C/Documents/sheets-done.txt" ]] && break; sleep 1; done
mkdir -p "$OUT"; cp "$C"/Documents/sheet-*.png "$OUT"/; [[ -d "$C/Documents/store" ]] && rm -rf "$OUT/store" && cp -R "$C/Documents/store" "$OUT/store"
ls "$OUT"
