import SwiftUI
import UIKit

struct Session: Codable { var date: Date; var minutes: Int; var tag: String? = nil }

final class Store: ObservableObject {
    @Published var sessions: [Session] = []
    @Published var goal: Int = { let g = UserDefaults.standard.integer(forKey: "goal"); return g == 0 ? 120 : g }() {
        didSet { UserDefaults.standard.set(goal, forKey: "goal") }
    }
    @Published var length: Int = { let g = UserDefaults.standard.integer(forKey: "len"); return g == 0 ? 15 : g }() {
        didSet { UserDefaults.standard.set(length, forKey: "len") }
    }
    @Published var grace: Int = { let g = UserDefaults.standard.integer(forKey: "grace"); return g == 0 ? 3 : g }() {
        didSet { UserDefaults.standard.set(grace, forKey: "grace") }
    }
    @Published var remindStart: Int = { let g = UserDefaults.standard.integer(forKey: "rs"); return g == 0 ? 8 : g }() {
        didSet { UserDefaults.standard.set(remindStart, forKey: "rs") }
    }
    @Published var remindEnd: Int = { let g = UserDefaults.standard.integer(forKey: "re"); return g == 0 ? 22 : g }() {
        didSet { UserDefaults.standard.set(remindEnd, forKey: "re") }
    }
    @Published var tag: String = UserDefaults.standard.string(forKey: "tag") ?? "Arbeit" {
        didSet { UserDefaults.standard.set(tag, forKey: "tag") }
    }
    static let tags: [(String, String)] = [("Arbeit", "briefcase.fill"), ("Lernen", "book.fill"), ("Lesen", "text.book.closed.fill"), ("Sport", "figure.run"), ("Sonstiges", "circle.grid.2x2.fill")]
    @Published var remindOn: Bool = (UserDefaults.standard.object(forKey: "remind") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(remindOn, forKey: "remind") }
    }
    @Published var soundOn: Bool = (UserDefaults.standard.object(forKey: "sound") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(soundOn, forKey: "sound") }
    }
    @Published var hapticOn: Bool = (UserDefaults.standard.object(forKey: "haptic") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(hapticOn, forKey: "haptic") }
    }
    let cal = Calendar.current
    init() {
        if let d = UserDefaults.standard.data(forKey: "s"), let s = try? JSONDecoder().decode([Session].self, from: d) { sessions = s }
    }
    func refreshReminders() { Reminders.refresh(today: today, goal: goal, enabled: remindOn, start: remindStart, end: remindEnd) }
    func add(_ m: Int) { sessions.append(Session(date: Date(), minutes: m, tag: tag)); save() }
    func delete(at i: Int) { guard sessions.indices.contains(i) else { return }; sessions.remove(at: i); save() }
    var tagTotals: [(String, Int)] { Store.tags.map { t in (t.0, sessions.filter { ($0.tag ?? "Sonstiges") == t.0 }.reduce(0) { $0 + $1.minutes }) } }
    var csv: String {
        let f = ISO8601DateFormatter()
        return "Datum,Minuten,Kategorie\n" + sessions.map { "\(f.string(from: $0.date)),\($0.minutes),\($0.tag ?? "")" }.joined(separator: "\n")
    }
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

enum AppTab: Hashable { case home, progress, settings }

@main struct FokusApp: App {
    @StateObject var store = Store()
    @State private var tab = AppTab.home
    @Environment(\.scenePhase) private var scenePhase
    init() {
        UITabBar.appearance().backgroundColor = UIColor(white: 0.05, alpha: 0.9)
        _ = Sound.shared
    }
    var body: some SwiftUI.Scene {
        WindowGroup {
            TabView(selection: $tab) {
                HomeView().tabItem { Label("Start", systemImage: "lock.shield.fill") }.tag(AppTab.home)
                ProgressTab().tabItem { Label("Fortschritt", systemImage: "chart.bar.fill") }.tag(AppTab.progress)
                SettingsView().tabItem { Label("Einstellungen", systemImage: "gearshape.fill") }.tag(AppTab.settings)
            }
            .tint(.white)
            .environmentObject(store)
            .preferredColorScheme(.dark)
            .onChange(of: tab) { _ in
                Sound.shared.play(.tap)
                Feedback.impact(.light)
            }
            .onAppear { store.refreshReminders() }
            .onChange(of: scenePhase) { _ in store.refreshReminders() }
            .onChange(of: store.sessions.count) { _ in store.refreshReminders() }
            .onChange(of: store.goal) { _ in store.refreshReminders() }
            .onChange(of: store.remindOn) { _ in store.refreshReminders() }
            .onChange(of: store.remindStart) { _ in store.refreshReminders() }
            .onChange(of: store.remindEnd) { _ in store.refreshReminders() }
        }
    }
}
