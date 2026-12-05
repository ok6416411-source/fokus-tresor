import SwiftUI
import RealityKit
import ARKit
import CoreMotion
import UserNotifications

struct Session: Codable { var date: Date; var minutes: Int }
func hap(_ s: UIImpactFeedbackGenerator.FeedbackStyle = .light) { UIImpactFeedbackGenerator(style: s).impactOccurred() }
func fmt(_ m: Int) -> String { m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m)m" }
let glow = LinearGradient(colors: [Color(red: 0.4, green: 0.9, blue: 1), Color(red: 0.45, green: 0.4, blue: 1), Color(red: 0.85, green: 0.4, blue: 1)], startPoint: .topLeading, endPoint: .bottomTrailing)

final class Store: ObservableObject {
    @Published var sessions: [Session] = []
    @Published var goal: Int = { let g = UserDefaults.standard.integer(forKey: "goal"); return g == 0 ? 120 : g }() {
        didSet { UserDefaults.standard.set(goal, forKey: "goal") }
    }
    @Published var length = 15
    let cal = Calendar.current
    init() {
        if let d = UserDefaults.standard.data(forKey: "s"), let s = try? JSONDecoder().decode([Session].self, from: d) { sessions = s }
    }
    func add(_ m: Int) { sessions.append(Session(date: Date(), minutes: m)); save() }
    func reset() { sessions = []; save() }
    func save() { if let d = try? JSONEncoder().encode(sessions) { UserDefaults.standard.set(d, forKey: "s") } }
    func minutes(on d: Date) -> Int { sessions.filter { cal.isDate($0.date, inSameDayAs: d) }.reduce(0) { $0 + $1.minutes } }
    func ago(_ i: Int) -> Date { cal.date(byAdding: .day, value: -i, to: Date())! }
    var today: Int { minutes(on: Date()) }
    var total: Int { sessions.reduce(0) { $0 + $1.minutes } }
    var longest: Int { sessions.map(\.minutes).max() ?? 0 }
    var avg: Int { sessions.isEmpty ? 0 : total / sessions.count }
    var week: [(String, Int)] { (0..<7).reversed().map { (ago($0).formatted(.dateTime.weekday(.abbreviated)), minutes(on: ago($0))) } }
    var weekTotal: Int { week.reduce(0) { $0 + $1.1 } }
    var streak: Int { var n = 0, i = today > 0 ? 0 : 1; while minutes(on: ago(i)) > 0 { n += 1; i += 1 }; return n }
    var best: Int {
        let days = Set(sessions.map { cal.startOfDay(for: $0.date) }).sorted()
        var b = 0, r = 0; var prev: Date?
        for d in days { if let p = prev, cal.date(byAdding: .day, value: 1, to: p) == d { r += 1 } else { r = 1 }; b = max(b, r); prev = d }
        return b
    }
    var rank: (name: String, progress: Double, next: Int) {
        let r = [("Neuling", 0), ("Fokus-Lehrling", 60), ("Tresorknacker", 300), ("Zen-Meister", 1000), ("Legende", 3000)]
        let i = r.lastIndex(where: { total >= $0.1 }) ?? 0
        if i + 1 >= r.count { return (r[i].0, 1, r[i].1) }
        return (r[i].0, min(1, Double(total - r[i].1) / Double(r[i + 1].1 - r[i].1)), r[i + 1].1)
    }
}

struct BG: View {
    var body: some View {
        ZStack {
            Color(red: 0.02, green: 0.02, blue: 0.05)
            RadialGradient(colors: [Color(red: 0.2, green: 0.3, blue: 0.9).opacity(0.35), .clear], center: .topLeading, startRadius: 10, endRadius: 450)
            RadialGradient(colors: [Color(red: 0.7, green: 0.2, blue: 0.9).opacity(0.25), .clear], center: .bottomTrailing, startRadius: 10, endRadius: 450)
        }.ignoresSafeArea()
    }
}

struct Card<C: View>: View {
    @ViewBuilder var c: C
    var body: some View {
        c.frame(maxWidth: .infinity, alignment: .leading).padding(16)
            .background(RoundedRectangle(cornerRadius: 22).fill(Color.white.opacity(0.07)))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.white.opacity(0.12)))
    }
}

@main struct FokusApp: App {
    @StateObject var store = Store()
    init() { UITabBar.appearance().backgroundColor = UIColor(white: 0.05, alpha: 0.9) }
    var body: some SwiftUI.Scene {
        WindowGroup {
            TabView {
                HomeView().tabItem { Label("Start", systemImage: "lock.shield.fill") }
                ProgressTab().tabItem { Label("Fortschritt", systemImage: "chart.bar.fill") }
                SettingsView().tabItem { Label("Einstellungen", systemImage: "gearshape.fill") }
            }
            .tint(.white).environmentObject(store).preferredColorScheme(.dark)
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var s: Store
    @State var vault = false
    @State var custom = false
    @State var pulse = false
    var body: some View {
        ZStack { BG()
        ScrollView { VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading) { Text("Fokus-Tresor").font(.title.bold()); Text("Handy sperren. Zeit zurückgewinnen.").foregroundColor(.gray).font(.footnote) }
                Spacer()
                Text("🔥 \(s.streak)").font(.headline).padding(.horizontal, 12).padding(.vertical, 8).background(Capsule().fill(Color.white.opacity(0.1)))
            }
            ZStack {
                Circle().fill(RadialGradient(colors: [Color.blue.opacity(pulse ? 0.35 : 0.15), .clear], center: .center, startRadius: 20, endRadius: 150)).frame(width: 300, height: 300)
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 16)
                Circle().trim(from: 0, to: min(1, CGFloat(s.today) / CGFloat(s.goal)))
                    .stroke(glow, style: StrokeStyle(lineWidth: 16, lineCap: .round)).rotationEffect(.degrees(-90))
                    .shadow(color: .blue.opacity(0.6), radius: 10).animation(.easeOut(duration: 1), value: s.today)
                VStack(spacing: 2) { Text("\(s.today)").font(.system(size: 64, weight: .bold, design: .rounded)); Text("von \(s.goal) Min").foregroundColor(.gray); Text("◎ Heutiger Fokus").font(.caption).foregroundColor(.gray).padding(.top, 4) }
            }.frame(width: 220, height: 220).frame(maxWidth: .infinity).padding(.vertical, 20)
            .onAppear { withAnimation(.easeInOut(duration: 2.5).repeatForever()) { pulse = true } }
            Text("Sitzungsdauer").foregroundColor(.gray).font(.subheadline)
            HStack { ForEach([5, 15, 30, 60], id: \.self) { m in
                Button("\(m) Min") { hap(); withAnimation { s.length = m; custom = false } }
                    .frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(s.length == m ? AnyShapeStyle(Color.white) : AnyShapeStyle(Color.white.opacity(0.08)))
                    .foregroundColor(s.length == m ? .black : .white).clipShape(Capsule())
            } }
            Button("Eigene" + ([5, 15, 30, 60].contains(s.length) ? "" : ": \(s.length) Min")) { hap(); withAnimation { custom.toggle() } }
                .frame(maxWidth: .infinity).padding(.vertical, 12).background(Color.white.opacity(0.08)).clipShape(Capsule())
            if custom { Stepper("\(s.length) Minuten", value: $s.length, in: 1...240) }
            Button { hap(.heavy); vault = true } label: {
                Label("Tresor öffnen", systemImage: "lock.fill").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 18)
                    .background(.white).foregroundColor(.black).clipShape(Capsule()).shadow(color: .white.opacity(0.3), radius: 12)
            }
            Card { VStack(alignment: .leading, spacing: 8) {
                HStack { Text("Rang").foregroundColor(.gray); Spacer(); Text(s.rank.name).bold() }
                ProgressView(value: s.rank.progress).tint(.cyan)
                Text(s.rank.progress >= 1 ? "Höchster Rang erreicht" : "Noch \(max(0, s.rank.next - s.total)) Min bis zum nächsten Rang").font(.caption).foregroundColor(.gray)
            } }
            HStack {
                Card { VStack(alignment: .leading) { Text("🔥"); Text("\(s.streak)").font(.title2.bold()); Text("Tage-Serie").foregroundColor(.gray).font(.caption) } }
                Card { VStack(alignment: .leading) { Text("🕐"); Text(fmt(s.total)).font(.title2.bold()); Text("Gesamtfokus").foregroundColor(.gray).font(.caption) } }
            }
        }.padding(20) }
        }
        .fullScreenCover(isPresented: $vault) { VaultFlow(minutes: s.length) }
    }
}

struct ProgressTab: View {
    @EnvironmentObject var s: Store
    var body: some View {
        ZStack { BG()
        ScrollView { VStack(spacing: 12) {
            Text("Fortschritt").font(.title2.bold())
            let items: [(String, String)] = [("HEUTE", fmt(s.today)), ("DIESE WOCHE", fmt(s.weekTotal)), ("AKTUELLE SERIE", "\(s.streak) Tage"), ("BESTE SERIE", "\(s.best) Tage")]
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(items, id: \.0) { i in Card { VStack(alignment: .leading, spacing: 6) { Text(i.0).font(.caption).foregroundColor(.gray); Text(i.1).font(.title3.bold()) } } }
            }
            Card { VStack(alignment: .leading) {
                Text("Diese Woche").bold()
                let mx = max(1, s.week.map(\.1).max() ?? 1)
                HStack(alignment: .bottom) { ForEach(Array(s.week.enumerated()), id: \.offset) { _, w in
                    VStack { RoundedRectangle(cornerRadius: 6).fill(glow).frame(height: max(4, CGFloat(w.1) / CGFloat(mx) * 90)); Text(w.0).font(.caption2).foregroundColor(.gray) }
                } }.frame(height: 120)
            } }
            Card { VStack(alignment: .leading) {
                Text("Erfolge").bold()
                let a: [(String, String, Bool)] = [("⭐", "Erster Fokus", s.sessions.count >= 1), ("🔥", "3 Tage", s.best >= 3), ("🔥", "7 Tage", s.best >= 7), ("🔥", "30 Tage", s.best >= 30), ("✅", "10 Sitzungen", s.sessions.count >= 10), ("🏆", "Legende", s.total >= 3000)]
                ScrollView(.horizontal, showsIndicators: false) { HStack(spacing: 14) { ForEach(a, id: \.1) { x in
                    VStack { Text(x.0).font(.title2).frame(width: 54, height: 54).background(Circle().fill(x.2 ? AnyShapeStyle(glow) : AnyShapeStyle(Color.white.opacity(0.1)))); Text(x.1).font(.caption2) }.opacity(x.2 ? 1 : 0.4)
                } } }
            } }
            Card { VStack(spacing: 10) {
                row("Gesamte Fokuszeit", fmt(s.total)); row("Abgeschlossene Sitzungen", "\(s.sessions.count)")
                row("Längste Sitzung", fmt(s.longest)); row("Ø Sitzung", fmt(s.avg))
            } }
        }.padding(20) }
        }
    }
    func row(_ a: String, _ b: String) -> some View { HStack { Text(a); Spacer(); Text(b).bold() } }
}

struct SettingsView: View {
    @EnvironmentObject var s: Store
    @State var ask = false
    var body: some View {
        ZStack { BG()
        Form {
            Stepper("Tagesziel: \(s.goal) Min", value: $s.goal, in: 5...600, step: 5)
            Section(footer: Text("Lege das Handy beim Start mit dem Display nach unten in den AR-Tresor. Hebst du es länger als 3 Sekunden an, scheitert die Sitzung. Am Ende bekommst du eine Benachrichtigung.")) {
                Button("Alle Daten löschen", role: .destructive) { ask = true }
            }
        }.scrollContentBackground(.hidden)
        }
        .confirmationDialog("Wirklich alles löschen?", isPresented: $ask) { Button("Löschen", role: .destructive) { s.reset() } }
    }
}

func makeVault() -> ModelEntity {
    let w: Float = 0.10, h: Float = 0.05, d: Float = 0.18, t: Float = 0.002
    let edge = UnlitMaterial(color: UIColor(red: 0.5, green: 0.9, blue: 1, alpha: 1))
    let root = ModelEntity(mesh: .generateBox(size: [w, h, d], cornerRadius: 0.004), materials: [UnlitMaterial(color: UIColor(red: 0.4, green: 0.7, blue: 1, alpha: 0.18))])
    func e(_ size: SIMD3<Float>, _ p: SIMD3<Float>) { let m = ModelEntity(mesh: .generateBox(size: size), materials: [edge]); m.position = p; root.addChild(m) }
    for a: Float in [-1, 1] { for b: Float in [-1, 1] {
        e([w, t, t], [0, a * h / 2, b * d / 2]); e([t, h, t], [a * w / 2, 0, b * d / 2]); e([t, t, d], [a * w / 2, b * h / 2, 0])
    } }
    root.position.y = h / 2
    root.generateCollisionShapes(recursive: true)
    return root
}

struct ARBox: UIViewRepresentable {
    @Binding var placed: Bool
    func makeCoordinator() -> Coord { Coord(self) }
    func makeUIView(context: Context) -> ARView {
        let v = ARView(frame: .zero)
        let c = ARWorldTrackingConfiguration(); c.planeDetection = [.horizontal]; v.session.run(c)
        let o = ARCoachingOverlayView(); o.session = v.session; o.goal = .horizontalPlane
        o.autoresizingMask = [.flexibleWidth, .flexibleHeight]; v.addSubview(o)
        v.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coord.tap(_:))))
        context.coordinator.view = v
        return v
    }
    func updateUIView(_ v: ARView, context: Context) {}
    static func dismantleUIView(_ v: ARView, coordinator: Coord) { v.session.pause() }
    final class Coord: NSObject {
        var p: ARBox; weak var view: ARView?; var placed = false
        init(_ p: ARBox) { self.p = p }
        @objc func tap(_ g: UITapGestureRecognizer) {
            guard let v = view, !placed,
                  let r = v.raycast(from: g.location(in: v), allowing: .estimatedPlane, alignment: .horizontal).first else { return }
            let a = AnchorEntity(world: r.worldTransform)
            let m = makeVault()
            a.addChild(m); v.scene.addAnchor(a)
            v.installGestures([.translation, .rotation, .scale], for: m)
            placed = true; hap(.medium)
            DispatchQueue.main.async { self.p.placed = true }
        }
    }
}

struct VaultFlow: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let minutes: Int
    enum Phase { case place, wait, run, ok, fail }
    @State var phase = Phase.place
    @State var placed = false
    @State var end = Date()
    @State var left = 0
    @State var down = false
    @State var upSince: Date?
    @State var pulse = false
    let mm = CMMotionManager()
    let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            BG()
            switch phase {
            case .place:
                ARBox(placed: $placed).ignoresSafeArea()
                VStack {
                    Text(placed ? "Fokuszone platziert\nVerschieben, zoomen, drehen. Dann bestätigen." : "Tippe auf den Tisch, um den Tresor zu platzieren")
                        .multilineTextAlignment(.center).padding().background(.ultraThinMaterial).clipShape(RoundedRectangle(cornerRadius: 18)).padding(.top, 60)
                    Spacer()
                    if placed { Button { hap(.heavy); startWait() } label: { Label("Tresor hier setzen", systemImage: "checkmark").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 18).background(.white).foregroundColor(.black).clipShape(Capsule()) }.padding(.horizontal, 24) }
                    Button("Abbrechen") { dismiss() }.padding(.bottom, 30).padding(.top, 8)
                }
            case .wait: ring("Lege dein Handy mit dem Display nach unten in den Tresor", "\(minutes):00", 0, "lock.open.fill")
            case .run: ring(down ? "Tresor verschlossen" : "Leg das Handy zurück!", String(format: "%d:%02d", left / 60, left % 60), 1 - Double(left) / Double(minutes * 60), down ? "lock.fill" : "exclamationmark.triangle.fill")
            case .ok:
                VStack(spacing: 20) { Text("🎉").font(.system(size: 80)).scaleEffect(pulse ? 1.2 : 0.8); Text("Geschafft!").font(.largeTitle.bold()); Text("\(minutes) Minuten Fokus gewonnen").foregroundColor(.gray)
                    Button("Fertig") { dismiss() }.buttonStyle(.borderedProminent).tint(.white).foregroundColor(.black) }
            case .fail:
                VStack(spacing: 20) { Text("💥").font(.system(size: 80)); Text("Abgebrochen").font(.title.bold()); Text("Du hast das Handy angehoben.").foregroundColor(.gray)
                    Button("Schließen") { dismiss() }.buttonStyle(.borderedProminent).tint(.white).foregroundColor(.black) }
            }
        }
        .onAppear { withAnimation(.easeInOut(duration: 1.4).repeatForever()) { pulse = true } }
        .onReceive(tick) { _ in step() }
        .onDisappear { mm.stopDeviceMotionUpdates(); UIApplication.shared.isIdleTimerDisabled = false; UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["end"]) }
    }
    func ring(_ a: String, _ t: String, _ p: Double, _ icon: String) -> some View {
        VStack(spacing: 28) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 12)
                Circle().trim(from: 0, to: p).stroke(glow, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90)).shadow(color: .blue, radius: 10)
                Image(systemName: icon).font(.system(size: 54)).foregroundStyle(glow).scaleEffect(pulse ? 1.12 : 0.95)
            }.frame(width: 240, height: 240)
            Text(t).font(.system(size: 64, weight: .bold, design: .rounded).monospacedDigit())
            Text(a).multilineTextAlignment(.center).foregroundColor(.gray).padding(.horizontal)
            Button("Abbrechen") { dismiss() }.foregroundColor(.gray)
        }
    }
    func startWait() {
        phase = .wait
        UIApplication.shared.isIdleTimerDisabled = true
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        mm.deviceMotionUpdateInterval = 0.2
        mm.startDeviceMotionUpdates(to: .main) { m, _ in down = (m?.gravity.z ?? 0) > 0.8 }
    }
    func step() {
        if phase == .wait, down {
            end = Date().addingTimeInterval(Double(minutes) * 60); left = minutes * 60; phase = .run; hap(.heavy)
            let c = UNMutableNotificationContent(); c.title = "Tresor geöffnet 🎉"; c.body = "\(minutes) Minuten Fokus geschafft."; c.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "end", content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: Double(minutes * 60), repeats: false)))
        } else if phase == .run {
            left = max(0, Int(end.timeIntervalSinceNow.rounded(.up)))
            if !down { upSince = upSince ?? Date(); if Date().timeIntervalSince(upSince!) > 3 { finish(false) } } else { upSince = nil }
            if left <= 0 { finish(true) }
        }
    }
    func finish(_ ok: Bool) {
        mm.stopDeviceMotionUpdates(); UIApplication.shared.isIdleTimerDisabled = false
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["end"])
        if ok { store.add(minutes) }
        UINotificationFeedbackGenerator().notificationOccurred(ok ? .success : .error)
        withAnimation { phase = ok ? .ok : .fail }
    }
}
