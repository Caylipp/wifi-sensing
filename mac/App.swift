import SwiftUI
import ServiceManagement

@main
struct WLANSensingApp: App {
    @StateObject private var monitor = Monitor()

    init() {
        // Testhilfe: `WLANSensing --snapshot out.png` rendert das Popover nach 6 s in eine Datei und beendet sich.
        if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
            let out = CommandLine.arguments[i + 1]
            let m = Monitor()
            _monitor = StateObject(wrappedValue: m)
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                let r = ImageRenderer(content: PopoverView(monitor: m).background(Color(nsColor: .windowBackgroundColor)))
                r.scale = 2
                if let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) {
                    try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: out))
                }
                NSApplication.shared.terminate(nil)
            }
        }
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView(monitor: monitor)
        } label: {
            MenuLabel(monitor: monitor)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuLabel: View {
    @ObservedObject var monitor: Monitor
    var body: some View {
        if monitor.rssi == nil {
            Image(systemName: "wifi.slash")
        } else {
            HStack(spacing: 3) {
                Image(systemName: monitor.state == .moving ? "figure.walk.motion" : "wifi")
                if let d = monitor.distance { Text(DistanceModel.label(d)) }
            }
        }
    }
}

struct PopoverView: View {
    @ObservedObject var monitor: Monitor

    var stateColor: Color {
        switch monitor.state { case .moving: .orange; case .calibrating: .blue; case .idle: .green }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if monitor.rssi == nil {
                Text("Kein WLAN verbunden").font(.headline)
            } else {
                HStack {
                    Circle().fill(stateColor).frame(width: 10, height: 10)
                    Text(monitor.state.rawValue).font(.title2.bold())
                }
                Sparkline(values: monitor.history).frame(height: 50)
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 4) {
                    row("Signal", "\(monitor.rssi ?? 0) dBm (Rauschen \(monitor.noise), Kanal \(monitor.channel))")
                    row("Entfernung", monitor.distance.map { "\(DistanceModel.label($0)) · \(DistanceModel.bucket($0))" } ?? "-")
                    row("Streuung", String(format: "%.2f dB (Schwelle %.2f)", monitor.motion, monitor.threshold))
                    row("Router", monitor.gateway.isEmpty ? "-" : monitor.gateway)
                    row("Latenz", monitor.latency.map { String(format: "%.1f ms, Jitter %.1f", $0, monitor.jitter) } ?? "-")
                }.font(.caption)
                Text("Entfernung ist ein grober Schätzwert (Wände, Möbel).").font(.caption2).foregroundStyle(.secondary)
            }
            Divider()
            HStack {
                Button("Kalibrieren (15 s, frei)") { monitor.calibrateMotion() }
                Button("Hier = 1 m") { monitor.calibrateOneMeter() }
            }
            Toggle("Mitteilung bei Bewegung", isOn: $monitor.notify).toggleStyle(.checkbox).font(.caption)
            LoginItemToggle()
            Button("Beenden") { NSApplication.shared.terminate(nil) }.keyboardShortcut("q")
        }
        .padding(14).frame(width: 340)
    }

    func row(_ k: String, _ v: String) -> some View {
        GridRow { Text(k).foregroundStyle(.secondary); Text(v) }
    }
}

/// Schalter "Beim Anmelden starten" über SMAppService.mainApp. Der Status wird immer vom System gelesen.
struct LoginItemToggle: View {
    @State private var enabled = SMAppService.mainApp.status == .enabled
    @State private var hint: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle("Beim Anmelden starten", isOn: Binding(
                get: { enabled },
                set: { set($0) }
            )).toggleStyle(.checkbox).font(.caption)
            if let hint { Text(hint).font(.caption2).foregroundStyle(.secondary) }
        }
        .onAppear { refresh() }
    }

    private func refresh() {
        let st = SMAppService.mainApp.status
        enabled = (st == .enabled)
        hint = st == .requiresApproval ? "Bitte in den Systemeinstellungen unter Anmeldeobjekte erlauben." : nil
    }

    private func set(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            refresh()
        } catch {
            refresh()
            hint = "Fehler: \(error.localizedDescription)"
        }
    }
}

struct Sparkline: View {
    let values: [Double]
    var body: some View {
        Canvas { ctx, size in
            guard values.count > 1, let lo = values.min(), let hi = values.max() else { return }
            let span = max(hi - lo, 4)
            var p = Path()
            for (i, v) in values.enumerated() {
                let pt = CGPoint(x: size.width * Double(i) / Double(values.count - 1), y: size.height * (1 - (v - lo) / span))
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            ctx.stroke(p, with: .color(.accentColor), lineWidth: 1.5)
        }
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 6))
    }
}
