// Kleiner Testrunner ohne XCTest: ./shared/test.sh
import Foundation

var failed = 0
func check(_ ok: Bool, _ name: String) {
    print(ok ? "ok    " : "FEHLER", name)
    if !ok { failed += 1 }
}

/// Speist `seconds` Sekunden mit 5 Hz ein; Wert aus `f(i)`.
func feed(_ d: MotionDetector, from t0: Double, seconds: Double, _ f: (Int) -> Double) -> Double {
    var t = t0, i = 0
    while t < t0 + seconds { d.push(t: t, value: f(i)); t += 0.2; i += 1 }
    return t
}

check(stddev([1, 2]) == 0, "stddev: zu wenige Werte = 0")
check(abs(stddev([2, 4, 4, 4, 5, 5, 7, 9]) - 2) < 1e-9, "stddev: bekannter Wert")

do {
    let d = MotionDetector(defaultThreshold: 1.5, minMargin: 0.4)
    _ = feed(d, from: 0, seconds: 10) { _ in -55 }
    check(d.state == .idle, "konstantes Signal = leer")
}
do {
    let d = MotionDetector(defaultThreshold: 1.5, minMargin: 0.4)
    _ = feed(d, from: 0, seconds: 10) { i in i % 2 == 0 ? -50 : -60 }
    check(d.state == .moving, "starkes Schwanken = Bewegung")
}
do {
    let d = MotionDetector(defaultThreshold: 1.5, minMargin: 0.4)
    d.calibrate(seconds: 15, now: 0)
    var t = feed(d, from: 0, seconds: 5) { _ in -55 }
    check(d.state == .calibrating, "Kalibrierung: Zustand kalibriere")
    t = feed(d, from: t, seconds: 11) { i in -55 + Double(i % 2) * 2 }
    check(d.state != .calibrating, "Kalibrierung endet")
    check(d.threshold >= 0.4, "Schwelle mindestens Mindestabstand (\(d.threshold))")
    // Rauschen im Kalibrierniveau bleibt leer
    t = feed(d, from: t, seconds: 8) { i in -55 + Double(i % 2) * 2 }
    check(d.state == .idle, "Kalibrierniveau = leer")
    t = feed(d, from: t, seconds: 8) { i in i % 2 == 0 ? -45 : -65 }
    check(d.state == .moving, "nach Kalibrierung: grosse Schwankung = Bewegung")
}
do {
    let d = MotionDetector(defaultThreshold: 1.5, minMargin: 0.4)
    _ = feed(d, from: 0, seconds: 10) { i in i % 2 == 0 ? -50 : -60 }
    d.reset()
    check(d.state == .idle && d.motion == 0, "reset")
}
check(DistanceModel().meters(rssi: -40) == 1, "Entfernung: Referenz = 1 m")
check(DistanceModel().meters(rssi: -70) > DistanceModel().meters(rssi: -50), "Entfernung waechst mit schwaecherem Signal")
check(DistanceModel.label(0.5) == "< 1 m" && DistanceModel.label(20) == "> 10 m", "Entfernungs-Label")
check(DistanceModel.bucket(1) == "nah" && DistanceModel.bucket(4) == "mittel" && DistanceModel.bucket(8) == "weit", "Entfernungs-Klasse")

print(failed == 0 ? "Alle Tests bestanden" : "\(failed) Test(s) fehlgeschlagen")
exit(failed == 0 ? 0 : 1)
