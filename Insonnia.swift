// Insonnia: icona nella barra dei menu per tenere il Mac sveglio anche a coperchio chiuso.
// Usa `pmset -a disablesleep 1/0` tramite sudo senza password (vedi install.sh).
import SwiftUI
import Foundation

let pmset = "/usr/bin/pmset"
let supportDir = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Application Support/Insonnia")
let deadlineFile = supportDir.appendingPathComponent("deadline")
let minBattery = 10  // sotto questa percentuale, a batteria, si spegne da solo

@discardableResult
func run(_ path: String, _ args: [String]) -> (Int32, String) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    let pipe = Pipe()
    p.standardOutput = pipe
    p.standardError = pipe
    do { try p.run() } catch { return (-1, "\(error)") }
    p.waitUntilExit()
    let out = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    return (p.terminationStatus, out)
}

final class Model: ObservableObject {
    @Published var active = false
    @Published var deadline: Date? = nil
    @Published var battery: Int? = nil
    @Published var onBattery = false
    @Published var error: String? = nil
    @Published var now = Date()
    private var timer: Timer?

    init() {
        try? FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private var ticks = 0
    func tick() {
        now = Date()
        if let d = deadline, d <= now {
            set(false)  // scaduto: lo spengo anche se il processo di riserva non è ancora partito
            return
        }
        ticks += 1
        if ticks % 5 == 0 { refresh() }
    }

    func refresh() {
        let (_, out) = run(pmset, ["-g"])
        active = out.split(separator: "\n").contains {
            $0.contains("SleepDisabled") && $0.trimmingCharacters(in: .whitespaces).hasSuffix("1")
        }
        if let s = try? String(contentsOf: deadlineFile, encoding: .utf8),
           let t = TimeInterval(s.trimmingCharacters(in: .whitespacesAndNewlines)), active {
            deadline = Date(timeIntervalSince1970: t)
        } else {
            deadline = nil
        }
        let (_, b) = run(pmset, ["-g", "batt"])
        onBattery = b.contains("'Battery Power'")
        if let r = b.range(of: #"(\d+)%"#, options: .regularExpression) {
            battery = Int(b[r].dropLast())
        }
        if active, onBattery, let lvl = battery, lvl <= minBattery {
            set(false)
            error = "Spento: batteria al \(lvl)%"
        }
    }

    func set(_ on: Bool, minutes: Int? = nil) {
        error = nil
        try? FileManager.default.removeItem(at: deadlineFile)  // annulla timer precedenti
        let (code, out) = run("/usr/bin/sudo", ["-n", pmset, "-a", "disablesleep", on ? "1" : "0"])
        if code != 0 {
            error = out.contains("password") ? "Manca il permesso: lancia install.sh" : out
            refresh()
            return
        }
        if on, let m = minutes {
            let end = Int(Date().timeIntervalSince1970) + m * 60
            try? String(end).write(to: deadlineFile, atomically: true, encoding: .utf8)
            // Riserva: si spegne anche se l'app viene chiusa. Agisce solo se la scadenza è ancora questa.
            let f = deadlineFile.path
            let script = "sleep \(m * 60); [ \"$(cat '\(f)' 2>/dev/null)\" = \"\(end)\" ] && /usr/bin/sudo -n \(pmset) -a disablesleep 0 && rm -f '\(f)'"
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/bin/sh")
            p.arguments = ["-c", "nohup /bin/sh -c '\(script.replacingOccurrences(of: "'", with: "'\\''"))' >/dev/null 2>&1 &"]
            try? p.run()
            p.waitUntilExit()
        }
        refresh()
    }

    var remaining: String? {
        guard let d = deadline else { return nil }
        let s = max(0, Int(d.timeIntervalSince(now)))
        return s >= 3600
            ? String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
            : String(format: "%d:%02d", s / 60, s % 60)
    }
}

struct Panel: View {
    @ObservedObject var m: Model
    let options: [(String, Int)] = [("15 min", 15), ("30 min", 30), ("1 h", 60), ("2 h", 120), ("4 h", 240)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: m.active ? "cup.and.saucer.fill" : "moon.zzz")
                    .font(.title2)
                    .foregroundStyle(m.active ? .orange : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(m.active ? "Resta sveglio" : "Sonno normale").font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                #if RENDER  // ImageRenderer non disegna i controlli AppKit: switch disegnato a mano
                Capsule().fill(Color.accentColor).frame(width: 38, height: 22)
                    .overlay(Circle().fill(.white).padding(2), alignment: .trailing)
                #else
                Toggle("", isOn: Binding(get: { m.active }, set: { m.set($0) }))
                    .toggleStyle(.switch).labelsHidden()
                #endif
            }

            Text("Per un tempo, poi si spegne da solo").font(.caption).foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(options, id: \.1) { o in
                    Button(o.0) { m.set(true, minutes: o.1) }
                        .buttonStyle(.bordered).controlSize(.small)
                }
            }

            if let e = m.error {
                Text(e).font(.caption).foregroundStyle(.red)
            }

            Divider()
            HStack {
                if let b = m.battery {
                    Label("\(b)%" + (m.onBattery ? " a batteria" : " in carica"),
                          systemImage: m.onBattery ? "battery.50" : "bolt.fill")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                #if RENDER
                Text("Esci").font(.caption).foregroundStyle(.blue)
                #else
                Button("Esci") { NSApp.terminate(nil) }
                    .buttonStyle(.borderless).font(.caption)
                #endif
            }
        }
        .padding(14)
        .frame(width: 300)
    }

    var subtitle: String {
        if !m.active { return "Il Mac dorme quando chiudi lo schermo" }
        if let r = m.remaining { return "Si spegne tra \(r)" }
        return "Anche a coperchio chiuso, finché non lo spegni"
    }
}

#if !RENDER
@main
struct InsonniaApp: App {
    @StateObject private var model = Model()
    var body: some Scene {
        MenuBarExtra {
            Panel(m: model)
        } label: {
            Image(systemName: model.active ? "cup.and.saucer.fill" : "cup.and.saucer")
        }
        .menuBarExtraStyle(.window)
    }
}
#endif
