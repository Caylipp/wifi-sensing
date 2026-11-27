# STAND wifi-sensing (2026-11-27)

## Was funktioniert
- Web-Prototyp (Simulation + Live per `node server.js`).
- Menüleisten-App `mac/` (SwiftUI MenuBarExtra, `mac/build.sh`, nur swiftc): Icon, Popover mit Zustand, Diagramm, RSSI, Streuung, Latenz, Entfernungsschätzung, Kalibrierung (15 s leer, „Hier = 1 m“), Mitteilung bei Bewegung (Schalter, max. 1/min).
- Gemeinsame Logik `shared/Sensing.swift` + Testrunner `shared/test.sh` (14 Prüfungen, grün).
- Gebaut und 5 s gestartet (Prozess lief), danach beendet. Menüleisten-Anzeige und Mitteilung nicht am Bildschirm geprüft.

## Nächste Schritte
- App am echten Bildschirm testen, Schwelle in der Praxis nachjustieren.
- Autostart (Login-Item) und eigenes Icon, falls gewünscht.
- `ios/` ist leer; iPhone nur Zusatz (CoreWLAN gibt es auf iOS nicht).

## Offene Fragen an Philipp
- Soll die App dauerhaft starten (Login-Item)?
- Mitteilungen standardmäßig an oder aus (jetzt aus)?
