import Foundation

struct Stats {
    var totalMin = 0, sessions = 0, bestStreak = 0, curStreak = 0, xp = 0, level = 1, friends = 0, longest = 0, free = 0
    var goalDays = 0, maxDayMin = 0, maxDaySessions = 0, maxWeekMin = 0, weekend = 0, night = 0, early = 0, activeDays = 0
    var tagMin: [String: Int] = [:], tagSessions: [String: Int] = [:]
    var weekday = [Int](repeating: 0, count: 8)
    var month = [Int](repeating: 0, count: 13)
    var hour = [Int](repeating: 0, count: 24)
    var dateMin: [String: Int] = [:], dateSessions: [String: Int] = [:]

    mutating func addKey(_ k: String, _ m: Int) { dateMin[k, default: 0] += m; dateSessions[k, default: 0] += 1 }

    static func easter(_ y: Int) -> (Int, Int) {
        let a = y % 19, b = y / 100, c = y % 100, d = b / 4, e = b % 4, f = (b + 8) / 25
        let g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30, i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7, m = (a + 11 * h + 22 * l) / 451
        let month = (h + l - 7 * m + 114) / 31, day = ((h + l - 7 * m + 114) % 31) + 1
        return (month, day)
    }

    init(_ s: Store) {
        totalMin = s.total; sessions = s.sessions.count; bestStreak = s.best; curStreak = s.streak
        xp = s.xp; level = s.level; friends = s.friendsAdded; longest = s.longest
        free = s.sessions.filter { $0.free == true }.count
        let cal = Calendar.current
        var dayMin: [String: Int] = [:], daySess: [String: Int] = [:], weekMin: [String: Int] = [:]
        for x in s.sessions {
            let c = cal.dateComponents([.year, .month, .day, .hour, .weekday, .weekOfYear, .yearForWeekOfYear], from: x.date)
            let y = c.year ?? 0, mo = c.month ?? 1, d = c.day ?? 1, h = c.hour ?? 0, wd = c.weekday ?? 1
            let dk = "\(y)-\(mo)-\(d)"
            dayMin[dk, default: 0] += x.minutes
            daySess[dk, default: 0] += 1
            weekMin["\(c.yearForWeekOfYear ?? 0)-\(c.weekOfYear ?? 0)", default: 0] += x.minutes
            weekday[wd] += 1; month[mo] += 1; hour[h] += 1
            if wd == 1 || wd == 7 { weekend += 1 }
            if h >= 22 || h < 5 { night += 1 }
            if h >= 5 && h < 8 { early += 1 }
            let tg = x.tag ?? "Sonstiges"
            tagMin[tg, default: 0] += x.minutes
            tagSessions[tg, default: 0] += 1
            addKey(String(format: "%02d-%02d", mo, d), x.minutes)
            if wd == 6 && d == 13 { addKey("f13", x.minutes) }
            let em = Stats.easter(y)
            if let e = cal.date(from: DateComponents(year: y, month: em.0, day: em.1)) {
                for (k, off) in [("easter", 0), ("karfreitag", -2), ("ostermontag", 1)] {
                    if let t = cal.date(byAdding: .day, value: off, to: e), cal.isDate(t, inSameDayAs: x.date) { addKey(k, x.minutes) }
                }
            }
        }
        goalDays = dayMin.values.filter { $0 >= s.goal }.count
        activeDays = dayMin.count
        maxDayMin = dayMin.values.max() ?? 0
        maxDaySessions = daySess.values.max() ?? 0
        maxWeekMin = weekMin.values.max() ?? 0
    }
}

struct Milestone: Identifiable {
    let id: String
    var title: String
    var detail: String
    let group: String
    let tier: Int
    let tiers: Int
    let target: Double
    let value: (Stats) -> Double
    var fixed: Int? = nil

    var rarity: Int {
        if let f = fixed { return f }
        let f = tiers > 1 ? Double(tier) / Double(tiers - 1) : 0
        return f < 0.35 ? 0 : f < 0.6 ? 1 : f < 0.82 ? 2 : f < 0.95 ? 3 : 4
    }
    var spec: OrbSpec { OrbSpec(seed: id, rarity: rarity) }
    static let rarityNames = ["Gewöhnlich", "Selten", "Episch", "Legendär", "Mythisch"]
    var rarityName: String { Milestone.rarityNames[rarity] }
}

enum Milestones {
    static let all: [Milestone] = build()

    static let specials: [(String, String)] = [
        ("12-24", "Heiligabend"), ("12-25", "1. Weihnachtstag"), ("12-26", "2. Weihnachtstag"), ("12-31", "Silvester"),
        ("01-01", "Neujahr"), ("01-06", "Heilige Drei Könige"), ("02-14", "Valentinstag"), ("02-29", "Schaltjahrtag"),
        ("03-08", "Weltfrauentag"), ("03-14", "Pi-Tag"), ("03-20", "Frühlingsanfang"), ("04-01", "Aprilscherz"),
        ("04-22", "Tag der Erde"), ("04-23", "Welttag des Buches"), ("05-01", "Tag der Arbeit"), ("05-04", "Star-Wars-Tag"),
        ("06-21", "Sommeranfang"), ("09-22", "Herbstanfang"), ("10-03", "Tag der Deutschen Einheit"), ("10-31", "Halloween"),
        ("11-11", "Martinstag"), ("12-06", "Nikolaus"), ("12-21", "Wintersonnenwende"),
        ("easter", "Ostersonntag"), ("karfreitag", "Karfreitag"), ("ostermontag", "Ostermontag"), ("f13", "Freitag der 13.")
    ]

    static func geo(_ a: Double, _ b: Double, _ n: Int) -> [Int] {
        var r: [Int] = []
        for i in 0..<n {
            var v = a * pow(b / a, Double(i) / Double(n - 1))
            if v >= 100 { let mag = pow(10, floor(log10(v)) - 1); v = (v / mag).rounded() * mag }
            var x = Int(v.rounded())
            if let l = r.last, x <= l { x = l + 1 }
            r.append(x)
        }
        return r
    }

    static func dur(_ m: Int) -> String {
        if m < 60 { return "\(m) Min" }
        let h = m / 60, r = m % 60
        if h >= 48 { return "\(h / 24) Tage" }
        return r == 0 ? "\(h) Std" : "\(h) Std \(r) Min"
    }

    private static func build() -> [Milestone] {
        var out: [Milestone] = []
        func series(_ key: String, _ group: String, _ targets: [Int], _ value: @escaping (Stats) -> Double,
                    _ title: (Int) -> String, _ detail: (Int) -> String) {
            for (i, t) in targets.enumerated() {
                out.append(Milestone(id: "\(key)-\(t)", title: title(t), detail: detail(t), group: group,
                                     tier: i, tiers: targets.count, target: Double(t), value: value))
            }
        }
        series("min", "Fokuszeit", geo(10, 200000, 70), { Double($0.totalMin) }, { "\(dur($0)) Fokus" }, { "Sammle insgesamt \(dur($0)) Fokuszeit." })
        series("ses", "Sitzungen", geo(1, 6000, 60), { Double($0.sessions) }, { "\($0) Sitzungen" }, { "Schließe \($0) Sitzungen ab." })
        series("streak", "Serie", geo(2, 1000, 45), { Double($0.bestStreak) }, { "\($0) Tage Serie" }, { "Erreiche eine Serie von \($0) Tagen." })
        series("days", "Serie", geo(1, 2000, 45), { Double($0.activeDays) }, { "\($0) aktive Tage" }, { "Sei an \($0) verschiedenen Tagen fokussiert." })
        series("xp", "XP", geo(50, 3_000_000, 60), { Double($0.xp) }, { "\($0) XP" }, { "Sammle insgesamt \($0) XP." })
        series("lvl", "XP", geo(2, 120, 50), { Double($0.level) }, { "Level \($0)" }, { "Erreiche Level \($0)." })
        series("long", "Fokuszeit", [5, 10, 15, 20, 25, 30, 40, 45, 50, 60, 75, 90, 105, 120, 150, 180, 210, 240, 300, 360, 420, 480, 540, 600],
               { Double($0.longest) }, { "Sitzung über \(dur($0))" }, { "Halte in einer einzigen Sitzung \(dur($0)) durch." })
        series("goal", "Tagesziel", geo(1, 1500, 45), { Double($0.goalDays) }, { "Tagesziel \($0)x erreicht" }, { "Erreiche dein Tagesziel an \($0) Tagen." })
        series("friends", "Freunde", [1, 2, 3, 4, 5, 7, 10, 15, 20, 30, 50, 75, 100], { Double($0.friends) }, { "\($0) Freunde" }, { "Füge \($0) Freunde hinzu." })
        series("free", "Freemodus", geo(1, 500, 25), { Double($0.free) }, { "\($0) Freemodus-Sitzungen" }, { "Schließe \($0) Sitzungen im Freemodus ab." })
        for (name, _) in Store.tags {
            series("tmin-\(name)", name, geo(10, 20000, 30), { Double($0.tagMin[name] ?? 0) }, { "\(name): \(dur($0))" }, { "Sammle \(dur($0)) in der Kategorie \(name)." })
            series("tses-\(name)", name, geo(1, 800, 20), { Double($0.tagSessions[name] ?? 0) }, { "\(name): \($0) Sitzungen" }, { "Schließe \($0) Sitzungen in der Kategorie \(name) ab." })
        }
        let wdNames = ["", "Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]
        for wd in 1...7 {
            series("wd\(wd)", "Wochentage", geo(1, 200, 18), { Double($0.weekday[wd]) }, { "\($0) Sitzungen am \(wdNames[wd])" }, { "Schließe \($0) Sitzungen an einem \(wdNames[wd]) ab." })
        }
        let moNames = ["", "Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember"]
        for mo in 1...12 {
            series("mo\(mo)", "Monate", [1, 2, 3, 5, 8, 12, 20, 30, 50, 80], { Double($0.month[mo]) }, { "\($0) Sitzungen im \(moNames[mo])" }, { "Schließe \($0) Sitzungen im \(moNames[mo]) ab." })
        }
        for hr in 0...23 {
            series("hr\(hr)", "Uhrzeiten", [1, 3, 7, 15, 30, 60, 120], { Double($0.hour[hr]) }, { "\($0) Sitzungen um \(hr) Uhr" }, { "Schließe \($0) Sitzungen zwischen \(hr) und \(hr + 1) Uhr ab." })
        }
        for (key, name) in specials {
            let defs: [(String, String, String, (Stats) -> Double, Double)] = [
                ("s1", "\(name): Sperrung abgeschlossen", "Schließe am Tag \(name) eine Sitzung ab.", { Double($0.dateSessions[key] ?? 0) }, 1),
                ("m60", "\(name): 1 Std Fokus", "Sammle am Tag \(name) 1 Std Fokuszeit.", { Double($0.dateMin[key] ?? 0) }, 60),
                ("s3", "\(name): 3 Sitzungen", "Schließe am Tag \(name) 3 Sitzungen ab.", { Double($0.dateSessions[key] ?? 0) }, 3),
                ("m180", "\(name): 3 Std Fokus", "Sammle am Tag \(name) 3 Std Fokuszeit.", { Double($0.dateMin[key] ?? 0) }, 180)
            ]
            for (i, d) in defs.enumerated() {
                out.append(Milestone(id: "date-\(key)-\(d.0)", title: d.1, detail: d.2, group: "Besondere Tage", tier: i, tiers: 4, target: d.4, value: d.3, fixed: min(4, 1 + i)))
            }
        }
        series("maxday", "Rekorde", geo(10, 1440, 30), { Double($0.maxDayMin) }, { "\(dur($0)) an einem Tag" }, { "Sammle an einem einzigen Tag \(dur($0)) Fokus." })
        series("maxses", "Rekorde", [2, 3, 4, 5, 6, 7, 8, 10, 12, 15, 20], { Double($0.maxDaySessions) }, { "\($0) Sitzungen an einem Tag" }, { "Schließe \($0) Sitzungen an einem Tag ab." })
        series("maxweek", "Rekorde", geo(30, 5000, 25), { Double($0.maxWeekMin) }, { "\(dur($0)) in einer Woche" }, { "Sammle in einer Woche \(dur($0)) Fokus." })
        series("wkend", "Uhrzeiten", geo(1, 300, 20), { Double($0.weekend) }, { "\($0) Wochenend-Sitzungen" }, { "Schließe \($0) Sitzungen am Wochenende ab." })
        series("night", "Uhrzeiten", geo(1, 300, 20), { Double($0.night) }, { "\($0) Nacht-Sitzungen" }, { "Schließe \($0) Sitzungen zwischen 22 und 5 Uhr ab." })
        series("early", "Uhrzeiten", geo(1, 300, 20), { Double($0.early) }, { "\($0) Früh-Sitzungen" }, { "Schließe \($0) Sitzungen zwischen 5 und 8 Uhr ab." })

        let ov: [String: (String, String, Int)] = [
            "ses-1": ("Das erste Mal", "Schließe deine erste Tresor-Sitzung ab.", 2),
            "friends-1": ("Erster Freund", "Füge deinen ersten Freund hinzu.", 2),
            "streak-2": ("Zwei Tage am Stück", "Fokussiere an 2 Tagen hintereinander.", 1),
            "goal-1": ("Erstes Tagesziel", "Erreiche zum ersten Mal dein Tagesziel.", 2),
            "free-1": ("Erster Freemodus", "Schließe deine erste Freemodus-Sitzung ab.", 1),
            "min-10": ("Zehn Minuten Ruhe", "Sammle deine ersten 10 Minuten Fokus.", 1)
        ]
        return out.map { m in
            guard let o = ov[m.id] else { return m }
            var n = m; n.title = o.0; n.detail = o.1; n.fixed = o.2
            return n
        }
    }
}

extension Store {
    @discardableResult
    func checkMilestones() -> [Milestone] {
        let st = Stats(self)
        var new: [Milestone] = []
        var u = unlocked
        for m in Milestones.all where u[m.id] == nil && m.value(st) >= m.target {
            u[m.id] = Date().timeIntervalSince1970
            new.append(m)
        }
        if !new.isEmpty { unlocked = u }
        return new
    }
    var unclaimed: [Milestone] {
        Milestones.all.filter { unlocked[$0.id] != nil && !claimed.contains($0.id) }.sorted { $0.rarity > $1.rarity }
    }
    func claim(_ ms: [Milestone]) { var c = claimed; ms.forEach { c.insert($0.id) }; claimed = c }
}
