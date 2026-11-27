import Foundation

func stddev(_ a: [Double]) -> Double {
    guard a.count >= 3 else { return 0 }
    let m = a.reduce(0, +) / Double(a.count)
    return (a.reduce(0) { $0 + ($1 - m) * ($1 - m) } / Double(a.count)).squareRoot()
}

enum SensingState: String {
    case idle = "leer"
    case moving = "Bewegung"
    case calibrating = "kalibriere ..."
}

/// Bewegungserkennung über die Streuung eines Messwerts (RSSI in dB oder Latenz in ms) im 3-s-Fenster.
/// Gleiche Logik wie im Web-Prototyp (core.js, RssiAnalyzer).
final class MotionDetector {
    private(set) var state: SensingState = .idle
    private(set) var motion = 0.0       // Streuung 3 s
    private(set) var slow = 0.0         // Streuung 10 s
    private(set) var threshold: Double
    private let minMargin: Double
    private var buf: [(t: Double, v: Double)] = []
    private var calUntil: Double?
    private var calVals: [Double] = []
    private var lastNext = SensingState.idle
    private var streak = 0

    init(defaultThreshold: Double, minMargin: Double) {
        threshold = defaultThreshold
        self.minMargin = minMargin
    }

    /// Schwelle = 2x typische Streuung (mindestens +minMargin), gemessen über `seconds` bei freier Strecke.
    func calibrate(seconds: Double, now: Double) { calUntil = now + seconds; calVals = [] }

    func push(t: Double, value: Double) {
        buf.append((t, value))
        buf.removeAll { t - $0.t > 10 }
        motion = stddev(buf.filter { t - $0.t <= 3 }.map(\.v))
        slow = stddev(buf.map(\.v))
        if let until = calUntil {
            if motion > 0 { calVals.append(motion) }
            if t >= until {
                let m = calVals.reduce(0, +) / Double(max(calVals.count, 1))
                threshold = max(m * 2, m + minMargin)
                calUntil = nil
            } else { state = .calibrating; return }
        }
        let next: SensingState = motion > threshold ? .moving : .idle
        streak = next == lastNext ? streak + 1 : 0
        lastNext = next
        if streak >= 4 { state = next }
    }

    func reset() { buf = []; state = .idle; motion = 0; slow = 0 }
}

/// Entfernung aus RSSI (Log-Distance-Modell). Grober Schätzwert: Wände und Möbel verfälschen stark.
struct DistanceModel {
    var rssiAt1m = -40.0
    var exponent = 2.5

    func meters(rssi: Double) -> Double { pow(10, (rssiAt1m - rssi) / (10 * exponent)) }

    static func label(_ m: Double) -> String {
        m < 1 ? "< 1 m" : m < 10 ? String(format: "≈ %.0f m", m.rounded()) : "> 10 m"
    }
    static func bucket(_ m: Double) -> String { m < 2.5 ? "nah" : m < 6 ? "mittel" : "weit" }
}
