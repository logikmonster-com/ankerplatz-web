#!/bin/zsh
# Baut das Info-PDF „Ankerplatz testen“ und die Instagram-Bilder neu (#250).
#
#   _pdf/bauen.sh            PDF und Bilder
#   _pdf/bauen.sh pdf        nur das PDF
#   _pdf/bauen.sh bilder     nur die Instagram-Bilder
#
# Braucht nur macOS mit Xcode bzw. den Command Line Tools (swift, WebKit).
# Quellen: ankerplatz-testen.html und instagram.html, Screenshots in bilder/
# (aus der Dev-App im Simulator, nur Beispieldaten).
# Ergebnis: assets/ankerplatz-testen.pdf und _pdf/instagram/01.png …
set -euo pipefail
cd "${0:A:h}"

TESTFLIGHT="https://testflight.apple.com/join/7Yk1vM1R"
was="${1:-alles}"

# swift legt sonst einen Modul-Cache im Home-Ordner an.
export TMPDIR="${TMPDIR:-/tmp}"
SWIFT=(swift -module-cache-path "$TMPDIR/ankerplatz-pdf-cache" bauen.swift)

"${SWIFT[@]}" qr "$TESTFLIGHT" qr-testflight.svg

if [[ $was == alles || $was == pdf ]]; then
  "${SWIFT[@]}" pdf ankerplatz-testen.html ../assets/ankerplatz-testen.pdf "Ankerplatz testen"
fi
if [[ $was == alles || $was == bilder ]]; then
  rm -f instagram/*.png(N)
  "${SWIFT[@]}" png instagram.html instagram 1080 1350
fi
