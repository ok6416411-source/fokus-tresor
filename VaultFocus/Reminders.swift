import Foundation
import UserNotifications

/// Erinnerung alle 1,5 Stunden (8 bis 22 Uhr), solange das Tagesziel nicht erreicht ist.
/// Wird bei jedem Start, Wechsel in den Hintergrund und nach jeder Sitzung neu geplant.
enum Reminders {
    static let interval: TimeInterval = 90 * 60

    static func refresh(today: Int, goal: Int, enabled: Bool, start: Int, end: Int, streak: Int) {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { reqs in
            let old = reqs.map(\.identifier).filter { $0.hasPrefix("remind-") }
            center.removePendingNotificationRequests(withIdentifiers: old)
            guard enabled else { return }
            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                guard granted else { return }
                schedule(today: today, goal: goal, start: start, end: end, streak: streak)
            }
        }
    }

    /// Serien-Erinnerung um 20 Uhr: Deine Serie ist in Gefahr
    private static func scheduleStreak(today: Int, streak: Int) {
        if streak == 0 && today == 0 { return }
        let cal = Calendar.current, now = Date(), sod = cal.startOfDay(for: now)
        for day in 0..<3 {
            let when = cal.date(byAdding: .day, value: day, to: sod)!.addingTimeInterval(20 * 3600)
            if when <= now || (day == 0 && today > 0) { continue }
            let c = UNMutableNotificationContent()
            c.title = "Deine Serie ist in Gefahr"
            c.body = day == 0 ? "Deine \(streak)-Tage-Serie endet heute Nacht. Eine kurze Sitzung rettet sie." : "Halte deine Serie am Leben. Starte eine Sitzung im Tresor."
            c.sound = .default
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: when)
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "remind-streak-\(day)", content: c,
                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }

    private static func schedule(today: Int, goal: Int, start: Int, end endH: Int, streak: Int) {
        scheduleStreak(today: today, streak: streak)
        guard endH > start else { return }
        let cal = Calendar.current, now = Date(), sod = cal.startOfDay(for: now)
        var slots: [(Date, Int)] = []
        for day in 0..<3 {
            let base = cal.date(byAdding: .day, value: day, to: sod)!
            let end = base.addingTimeInterval(Double(endH) * 3600)
            var d: Date
            let remaining: Int
            if day == 0 {
                if today >= goal { continue }
                d = max(now.addingTimeInterval(interval), base.addingTimeInterval(Double(start) * 3600))
                remaining = goal - today
            } else {
                d = base.addingTimeInterval(Double(start) * 3600)
                remaining = goal
            }
            while d <= end { slots.append((d, remaining)); d = d.addingTimeInterval(interval) }
        }
        for (i, s) in slots.enumerated() {
            let c = UNMutableNotificationContent()
            c.title = "Zeit für den Tresor"
            c.body = "Noch \(s.1) Min bis zu deinem Tagesziel. Lege dein Handy weg und fokussiere dich."
            c.sound = .default
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: s.0)
            UNUserNotificationCenter.current().add(UNNotificationRequest(
                identifier: "remind-\(i)", content: c,
                trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)))
        }
    }
}
