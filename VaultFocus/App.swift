import SwiftUI
import WidgetKit
import UIKit

struct Session: Codable { var date: Date; var minutes: Int; var tag: String? = nil; var free: Bool? = nil }

struct Reward {
    var base = 0, goal = 0, streak = 0, streakDays = 0
    var extended = false
    var total: Int { base + goal + streak }
}

final class Store: ObservableObject {
    @Published var sessions: [Session] = []
    @Published var goal: Int = { let g = UserDefaults.standard.integer(forKey: "goal"); return g == 0 ? 120 : g }() {
        didSet { UserDefaults.standard.set(goal, forKey: "goal") }
    }
    @Published var length: Int = (UserDefaults.standard.object(forKey: "len") as? Int) ?? 15 {
        didSet { UserDefaults.standard.set(length, forKey: "len") }
    }
    @Published var xp: Int = UserDefaults.standard.integer(forKey: "xp") {
        didSet { UserDefaults.standard.set(xp, forKey: "xp") }
    }
    @Published var playerName: String = {
        if let n = UserDefaults.standard.string(forKey: "pname") { return n }
        let n = "Spieler\(Int.random(in: 100...999))"
        UserDefaults.standard.set(n, forKey: "pname"); return n
    }() { didSet { UserDefaults.standard.set(playerName, forKey: "pname") } }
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
    @Published var unlocked: [String: Double] = (UserDefaults.standard.dictionary(forKey: "unlocked") as? [String: Double]) ?? [:] {
        didSet { UserDefaults.standard.set(unlocked, forKey: "unlocked") }
    }
    @Published var claimed: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "claimed") ?? []) {
        didSet { UserDefaults.standard.set(Array(claimed), forKey: "claimed") }
    }
    @Published var friendsAdded: Int = UserDefaults.standard.integer(forKey: "friendsAdded") {
        didSet { UserDefaults.standard.set(friendsAdded, forKey: "friendsAdded") }
    }
    @Published var hardMode: Bool = UserDefaults.standard.bool(forKey: "hard") {
        didSet { UserDefaults.standard.set(hardMode, forKey: "hard") }
    }
    @Published var lessonDone: [String: Int] = (UserDefaults.standard.dictionary(forKey: "lessonDone") as? [String: Int]) ?? [:] {
        didSet { UserDefaults.standard.set(lessonDone, forKey: "lessonDone") }
    }
    @Published var puzzleDone: [Int] = (UserDefaults.standard.array(forKey: "puzzleDone") as? [Int]) ?? [] {
        didSet { UserDefaults.standard.set(puzzleDone, forKey: "puzzleDone") }
    }
    func addXP(_ n: Int) { xp += AccountStore.shared.isPro ? Int(Double(n) * 1.25) : n }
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
        if UserDefaults.standard.object(forKey: "xp") == nil { xp = sessions.reduce(0) { $0 + 10 + $1.minutes * 3 } }
    }
    var level: Int { Int((Double(xp) / 60).squareRoot()) + 1 }
    var levelFloor: Int { 60 * (level - 1) * (level - 1) }
    var levelNext: Int { 60 * level * level }
    var levelProgress: Double { Double(xp - levelFloor) / Double(max(1, levelNext - levelFloor)) }
    var rankName: String {
        let r = [(1, "Neuling"), (3, "Fokus-Lehrling"), (6, "Tresorknacker"), (10, "Zen-Meister"), (15, "Legende")]
        return r.last(where: { level >= $0.0 })?.1 ?? "Neuling"
    }
    func syncBoard() { let n0 = AccountStore.shared.display; let x = xp, st = streak, t = total, n = n0.isEmpty ? playerName : n0; Task { @MainActor in await Backend.shared.sync(xp: x, streak: st, minutes: t, name: n) } }
    /// XP: Tresor-Sitzung 10 + 3 pro Minute, Freemodus nur 1 pro Minute, Tagesziel +50, Serien-Bonus beim ersten Fokus des Tages
    func award(minutes m: Int, free: Bool) -> Reward {
        var r = Reward()
        let before = today
        sessions.append(Session(date: Date(), minutes: m, tag: tag, free: free)); save()
        r.base = free ? max(1, m) : 10 + m * 3
        if AccountStore.shared.isPro { r.base = Int(Double(r.base) * 1.25) }
        if before < goal && today >= goal { r.goal = 50 }
        if before == 0 { r.extended = true; r.streakDays = streak; r.streak = min(streak, 10) * 5 }
        xp += r.total
        syncBoard()
        return r
    }
    func refreshReminders() {
        Reminders.refresh(today: today, goal: goal, enabled: remindOn, start: remindStart, end: remindEnd, streak: streak)
        pushWidget()
    }
    func pushWidget() {
        let w = (0..<7).reversed().map { minutes(on: ago($0)) }
        SharedData.write(SharedData.Snapshot(streak: streak, today: today, goal: goal, xp: xp, level: level, week: Array(w), doneToday: today > 0))
        WidgetCenter.shared.reloadAllTimelines()
    }
    func add(_ m: Int) { sessions.append(Session(date: Date(), minutes: m, tag: tag)); save() }
    func delete(at i: Int) { guard sessions.indices.contains(i) else { return }; sessions.remove(at: i); save() }
    var tagTotals: [(String, Int)] { Store.tags.map { t in (t.0, sessions.filter { ($0.tag ?? "Sonstiges") == t.0 }.reduce(0) { $0 + $1.minutes }) } }
    var csv: String {
        let f = ISO8601DateFormatter()
        return "Datum,Minuten,Kategorie\n" + sessions.map { "\(f.string(from: $0.date)),\($0.minutes),\($0.tag ?? "")" }.joined(separator: "\n")
    }
    func reset() { sessions = []; xp = 0; unlocked = [:]; claimed = []; friendsAdded = 0; lessonDone = [:]; puzzleDone = []; save() }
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

enum AppTab: Hashable { case home, progress, learn, board, collection, settings }

@main struct FokusApp: App {
    @StateObject var store = Store()
    @State private var tab = AppTab.home
    @AppStorage("onboarded") private var onboarded = false
    @ObservedObject private var ui = UIState.shared
    @Environment(\.scenePhase) private var scenePhase
    init() {
        UITabBar.appearance().backgroundColor = UIColor(white: 0.05, alpha: 0.9)
        _ = Sound.shared
    }
    var body: some SwiftUI.Scene {
        WindowGroup {
            TabView(selection: $tab) {
                HomeView().tabItem { Label("Start", systemImage: "lock.shield.fill") }.tag(AppTab.home)
                LearnView().tabItem { Label("Lernen", systemImage: "graduationcap.fill") }.tag(AppTab.learn)
                LeaderboardView().tabItem { Label("Rangliste", systemImage: "trophy.fill") }.tag(AppTab.board)
                CollectionView().tabItem { Label("Sammlung", systemImage: "sparkles") }.tag(AppTab.collection)
                SettingsView().tabItem { Label("Einstellungen", systemImage: "gearshape.fill") }.tag(AppTab.settings)
            }
            .tint(.white)
            .environmentObject(store)
            .preferredColorScheme(.dark)
            .onChange(of: tab) { _ in
                Sound.shared.play(.tap)
                Feedback.impact(.light)
            }
            .onAppear { store.refreshReminders(); store.syncBoard(); store.checkMilestones() }
            .onChange(of: scenePhase) { _ in store.refreshReminders() }
            .onChange(of: store.sessions.count) { _ in store.refreshReminders(); store.checkMilestones() }
            .onChange(of: store.friendsAdded) { _ in store.checkMilestones() }
            .onChange(of: store.goal) { _ in store.refreshReminders() }
            .onChange(of: store.remindOn) { _ in store.refreshReminders() }
            .onChange(of: store.remindStart) { _ in store.refreshReminders() }
            .onChange(of: store.remindEnd) { _ in store.refreshReminders() }
            .sheet(isPresented: $ui.paywall) { PaywallView() }
            .sheet(isPresented: $ui.account) { AccountView() }
            .fullScreenCover(isPresented: Binding(get: { !onboarded }, set: { _ in })) { OnboardingView { onboarded = true } }
        }
    }
}
