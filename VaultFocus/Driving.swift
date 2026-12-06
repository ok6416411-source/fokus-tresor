import Foundation
import CoreMotion

/// Erkennt Autofahrten, damit der Fahrt-Modus (ohne Tresor-Box) angeboten werden kann
final class Driving: ObservableObject {
    static let shared = Driving()
    @Published var driving = false
    private let mgr = CMMotionActivityManager()
    private var started = false
    func start() {
        guard !started, CMMotionActivityManager.isActivityAvailable() else { return }
        started = true
        mgr.startActivityUpdates(to: .main) { [weak self] a in self?.driving = a?.automotive ?? false }
    }
}
