import Foundation
import FamilyControls
import ManagedSettings

/// Harter Modus: waehrend einer Sitzung werden die ueber den Apple-Picker gewaehlten Apps gesperrt.
/// Braucht die Family-Controls-Berechtigung (siehe project-screentime.yml).
@MainActor
final class ScreenTime: ObservableObject {
    static let shared = ScreenTime()
    @Published var selection = FamilyActivitySelection() { didSet { save() } }
    @Published var status = ""
    @Published var authorized = false
    private let shield = ManagedSettingsStore()

    init() {
        if let d = UserDefaults.standard.data(forKey: "famsel"),
           let s = try? JSONDecoder().decode(FamilyActivitySelection.self, from: d) { selection = s }
        authorized = AuthorizationCenter.shared.authorizationStatus == .approved
        UserDefaults.standard.set(authorized, forKey: "stOK")
    }

    private func save() {
        if let d = try? JSONEncoder().encode(selection) { UserDefaults.standard.set(d, forKey: "famsel") }
    }

    var hasSelection: Bool {
        !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty || !selection.webDomainTokens.isEmpty
    }

    func authorize() async -> Bool {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            status = ""
            authorized = true
            UserDefaults.standard.set(true, forKey: "stOK")
            return true
        } catch {
            authorized = false
            UserDefaults.standard.set(false, forKey: "stOK")
            status = "Bildschirmzeit ist in dieser Installation nicht freigegeben. Dafür braucht die App die Family-Controls-Berechtigung (bezahltes Apple-Entwicklerkonto, Signierung in Xcode)."
            return false
        }
    }

    func block() {
        shield.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        shield.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
        shield.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
    }

    func unblock() { shield.clearAllSettings() }
}
