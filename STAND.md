# STAND wifi-sensing (2026-11-27)

## Was funktioniert
- Web-Prototyp (Simulation + Live per `node server.js`).
- Menüleisten-App `mac/` (SwiftUI MenuBarExtra, `mac/build.sh`, nur swiftc): Icon, Popover mit Zustand, Diagramm, RSSI, Streuung, Latenz, Entfernungsschätzung, Kalibrierung (15 s leer, „Hier = 1 m“), Mitteilung bei Bewegung (Schalter, max. 1/min), eigenes App-Icon (`mac/icon/icon.svg` -> `AppIcon.icns` per `mac/icon/make-icns.sh`, in `build.sh` eingebunden), Schalter „Beim Anmelden starten“ (SMAppService.mainApp, zeigt echten Status, Standard aus, nicht eingeschaltet).
- Gemeinsame Logik `shared/Sensing.swift` + Testrunner `shared/test.sh` (14 Prüfungen, grün).
- Gebaut und 5 s gestartet (Prozess lief), danach beendet. Menüleisten-Anzeige und Mitteilung nicht am Bildschirm geprüft.

## Nächste Schritte
- App am echten Bildschirm testen, Schwelle in der Praxis nachjustieren.
- Schalter „Beim Anmelden starten“ am echten Bildschirm testen (nur bei Bedarf einschalten; ggf. Freigabe in Systemeinstellungen nötig).
- `ios/` ist leer; iPhone nur Zusatz (CoreWLAN gibt es auf iOS nicht).

## Offene Fragen an Philipp
- Soll die App dauerhaft starten (Login-Item)? Jetzt per Schalter im Popover selbst entscheidbar.
- Mitteilungen standardmäßig an oder aus (jetzt aus)?
