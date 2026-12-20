# ankerplatz-web

Öffentliche Webseite der App Ankerplatz (Start, Hilfe, Datenschutz, Impressum) – GitHub Pages unter https://ankerplatz.logikmonster.com.

## Info-PDF „Ankerplatz testen“ und Instagram-Bilder (#250)

Das PDF für neue Tester liegt unter `assets/ankerplatz-testen.pdf` (verlinkt auf Start, Hilfe und Datenschutz). Quelle und Bau-Skript stehen in `_pdf/` – Ordner mit `_` veröffentlicht Jekyll nicht.

| Datei | Inhalt |
|---|---|
| `_pdf/ankerplatz-testen.html` | Text und Gestaltung des PDF, je `.seite` eine A4-Seite |
| `_pdf/instagram.html` | vier Bilder 1080 × 1350 aus denselben Inhalten |
| `_pdf/gemeinsam.css` | Farben der App (monsterform, Ankerplatz · Meer) und Schrift Manrope |
| `_pdf/bilder/` | Screenshots aus der Dev-App im Simulator, nur Beispieldaten |
| `_pdf/schrift/` | Manrope (SIL Open Font License, `OFL.txt`) |
| `_pdf/bauen.swift`, `_pdf/bauen.sh` | bauen PDF, QR-Code und Bilder mit WebKit |
| `_pdf/instagram/` | fertige Instagram-Bilder (nicht verlinkt) |

Neu bauen (nur macOS mit Xcode bzw. Command Line Tools, nichts zu installieren):

```bash
_pdf/bauen.sh          # PDF und Bilder
_pdf/bauen.sh pdf      # nur das PDF
_pdf/bauen.sh bilder   # nur die Instagram-Bilder
```

Der TestFlight-Link für den QR-Code steht oben in `_pdf/bauen.sh` und im Text von `ankerplatz-testen.html`. Ändert sich der Link, beide Stellen anpassen und neu bauen. Im PDF stehen keine Namen von Testern und keine privaten Telefonnummern.
