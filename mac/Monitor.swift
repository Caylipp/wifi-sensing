import CoreWLAN
import UserNotifications
import SwiftUI

final class Monitor: ObservableObject {
    @Published var rssi: Int?
    @Published var noise = 0
    @Published var channel = 0
    @Published var avgRssi: Double?
    @Published var latency: Double?
    @Published var jitter = 0.0
    @Published var state = SensingState.idle
    @Published var motion = 0.0
    @Published var threshold = 1.5
    @Published var history: [Double] = []
    @Published var gateway = ""
    @Published var notify = UserDefaults.standard.bool(forKey: "notify") {
        didSet {
            UserDefaults.standard.set(notify, forKey: "notify")
            if notify { UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in } }
        }
    }
    private var lastNotified = 0.0
    @Published var model = DistanceModel(rssiAt1m: UserDefaults.standard.object(forKey: "rssi1m") as? Double ?? -40)

    private let detector = MotionDetector(defaultThreshold: 1.5, minMargin: 0.4)
    private var recent: [(t: Double, v: Double)] = []
    private var lat: [(t: Double, v: Double)] = []
    private var timer: Timer?
    private var ping: Process?

    var distance: Double? { avgRssi.map { model.meters(rssi: $0) } }

    init() {
        gateway = Monitor.defaultGateway()
        startPing()
        timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.tick() }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: nil) { [weak self] _ in
            self?.ping?.terminate()
        }
    }

    private func tick() {
        guard let i = CWWiFiClient.shared().interface(), i.rssiValue() != 0 else {
            rssi = nil; avgRssi = nil; state = .idle; detector.reset(); return
        }
        let t = Date().timeIntervalSince1970, v = Double(i.rssiValue())
        rssi = Int(v); noise = i.noiseMeasurement(); channel = i.wlanChannel()?.channelNumber ?? 0
        detector.push(t: t, value: v)
        let was = state
        state = detector.state; motion = detector.motion; threshold = detector.threshold
        if notify, was != .moving, state == .moving, t - lastNotified > 60 { lastNotified = t; sendNotification() }
        recent.append((t, v)); recent.removeAll { t - $0.t > 3 }
        avgRssi = recent.map(\.v).reduce(0, +) / Double(recent.count)
        history.append(v); if history.count > 100 { history.removeFirst() }
    }

    private func sendNotification() {
        let c = UNMutableNotificationContent()
        c.title = "WLAN-Sensing"; c.body = "Bewegung erkannt"
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }

    func calibrateMotion() { detector.calibrate(seconds: 15, now: Date().timeIntervalSince1970) }

    /// "Hier = 1 m": aktueller 3-s-Mittelwert wird zur Referenz.
    func calibrateOneMeter() {
        guard let a = avgRssi else { return }
        model.rssiAt1m = a
        UserDefaults.standard.set(a, forKey: "rssi1m")
    }

    // Ping zum Router: erzeugt Verkehr (RSSI aktualisiert sich dann laufend) und liefert Latenz/Jitter.
    private func startPing() {
        guard !gateway.isEmpty else { return }
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: "/sbin/ping")
        p.arguments = ["-i", "0.2", gateway]
        p.standardOutput = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] h in
            guard let s = String(data: h.availableData, encoding: .utf8) else { return }
            for line in s.split(separator: "\n") {
                guard let r = line.range(of: "time="), let ms = Double(line[r.upperBound...].prefix { $0 != " " }) else { continue }
                DispatchQueue.main.async { self?.addLatency(ms) }
            }
        }
        try? p.run()
        ping = p
    }

    private func addLatency(_ ms: Double) {
        let t = Date().timeIntervalSince1970
        lat.append((t, ms)); lat.removeAll { t - $0.t > 3 }
        latency = ms; jitter = stddev(lat.map(\.v))
    }

    static func defaultGateway() -> String {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: "/sbin/route")
        p.arguments = ["-n", "get", "default"]
        p.standardOutput = pipe
        try? p.run(); p.waitUntilExit()
        let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return out.split(separator: "\n").first { $0.contains("gateway:") }
            .map { $0.split(separator: ":").last!.trimmingCharacters(in: .whitespaces) } ?? ""
    }
}
