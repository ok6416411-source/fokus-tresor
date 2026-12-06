import Foundation

/// Daten fuer die Home-Screen-Widgets (ueber App Group geteilt)
enum SharedData {
    static let group = "group.com.fokus.tresor"
    static var defaults: UserDefaults? { UserDefaults(suiteName: group) }

    struct Snapshot: Codable {
        var streak = 0
        var today = 0
        var goal = 120
        var xp = 0
        var level = 1
        var week: [Int] = Array(repeating: 0, count: 7)
        var doneToday = false
    }

    static func write(_ s: Snapshot) {
        if let d = try? JSONEncoder().encode(s) { defaults?.set(d, forKey: "snap") }
    }
    static func read() -> Snapshot {
        if let d = defaults?.data(forKey: "snap"), let s = try? JSONDecoder().decode(Snapshot.self, from: d) { return s }
        return Snapshot()
    }
}
