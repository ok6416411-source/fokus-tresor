import Foundation
import ActivityKit

/// Live-Aktivitaet: Sperrbildschirm und Dynamic Island zeigen die Fokuszeit, auch wenn die App im Hintergrund ist
@MainActor
final class LiveFocus {
    static let shared = LiveFocus()
    private var activity: Activity<FocusAttributes>?

    func start(tag: String, start: Date, end: Date?) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        stop()
        let state = FocusAttributes.ContentState(start: start, end: end)
        activity = try? Activity.request(attributes: FocusAttributes(tag: tag),
                                         content: .init(state: state, staleDate: end?.addingTimeInterval(120)),
                                         pushType: nil)
    }

    func stop() {
        let a = activity
        activity = nil
        Task { await a?.end(nil, dismissalPolicy: .immediate) }
    }
}

enum Live {
    static func start(tag: String, start: Date, end: Date?) { Task { @MainActor in LiveFocus.shared.start(tag: tag, start: start, end: end) } }
    static func stop() { Task { @MainActor in LiveFocus.shared.stop() } }
}
