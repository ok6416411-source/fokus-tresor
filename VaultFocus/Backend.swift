import Foundation

enum Config {
    /// Supabase-Projekt fuer Rangliste und Freunde (Schema: supabase/schema.sql)
    static let url = "https://hwxrfawfnyigtsheemol.supabase.co"
    /// Oeffentlicher (publishable/anon) Key des Projekts. Leer = Rangliste noch nicht verbunden.
    static let key = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imh3eHJmYXdmbnlpZ3RzaGVlbW9sIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTM0NDM5NzYsImV4cCI6MjEwOTAxOTk3Nn0.4wSy3GmafpoLP9I_SK2miBhT_WyNoSe32fDeVvxqplE"
}

struct Entry: Codable, Identifiable {
    var rank: Int
    var name: String
    var xp: Int
    var streak: Int
    var code: String
    var me: Bool
    var id: String { code }
}

@MainActor
final class Backend: ObservableObject {
    static let shared = Backend()
    @Published var world: [Entry] = []
    @Published var friends: [Entry] = []
    @Published var myRank: Int?
    @Published var message = ""
    @Published var loading = false
    @Published var myCode = UserDefaults.standard.string(forKey: "pcode") ?? ""
    private let d = UserDefaults.standard

    var configured: Bool { !Config.key.isEmpty }
    private var pid: String { d.string(forKey: "pid") ?? "" }
    private var secret: String { d.string(forKey: "psecret") ?? "" }

    private func call(_ fn: String, _ body: [String: Any]) async throws -> Data {
        var req = URLRequest(url: URL(string: "\(Config.url)/rest/v1/rpc/\(fn)")!)
        req.httpMethod = "POST"
        req.timeoutInterval = 15
        req.setValue(Config.key, forHTTPHeaderField: "apikey")
        if !Config.key.hasPrefix("sb_") { req.setValue("Bearer \(Config.key)", forHTTPHeaderField: "Authorization") }
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    private func ensureRegistered(name: String) async throws {
        if !pid.isEmpty { return }
        let data = try await call("fokus_register", ["p_name": name])
        if let o = try JSONSerialization.jsonObject(with: data) as? [String: Any],
           let id = o["id"] as? String, let s = o["secret"] as? String, let c = o["code"] as? String {
            d.set(id, forKey: "pid"); d.set(s, forKey: "psecret"); d.set(c, forKey: "pcode")
            myCode = c
        }
    }

    func sync(xp: Int, streak: Int, minutes: Int, name: String) async {
        guard configured else { return }
        do {
            try await ensureRegistered(name: name)
            _ = try await call("fokus_submit", ["p_id": pid, "p_secret": secret, "p_name": name,
                                                "p_xp": xp, "p_streak": streak, "p_minutes": minutes])
        } catch { message = "Keine Verbindung zur Rangliste" }
    }

    func load() async {
        guard configured else { return }
        loading = true
        defer { loading = false }
        do {
            let w = try await call("fokus_leaderboard", ["p_id": pid.isEmpty ? NSNull() : pid as Any, "p_limit": 50])
            world = try JSONDecoder().decode([Entry].self, from: w)
            if !pid.isEmpty {
                let f = try await call("fokus_friends", ["p_id": pid, "p_secret": secret])
                friends = try JSONDecoder().decode([Entry].self, from: f)
                let r = try await call("fokus_my_rank", ["p_id": pid])
                myRank = try? JSONDecoder().decode(Int.self, from: r)
            }
            message = ""
        } catch { message = "Keine Verbindung zur Rangliste" }
    }

    func addFriend(_ code: String) async -> String {
        guard configured, !pid.isEmpty else { return "Noch nicht verbunden" }
        do {
            let r = try await call("fokus_add_friend", ["p_id": pid, "p_secret": secret, "p_code": code])
            switch (try? JSONDecoder().decode(String.self, from: r)) ?? "" {
            case "ok": await load(); return "Freund hinzugefügt"
            case "not_found": return "Code nicht gefunden"
            case "self": return "Das ist dein eigener Code"
            default: return "Fehler beim Hinzufügen"
            }
        } catch { return "Keine Verbindung" }
    }
}
