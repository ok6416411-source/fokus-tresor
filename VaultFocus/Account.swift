import SwiftUI
import CryptoKit
import StoreKit

final class UIState: ObservableObject {
    static let shared = UIState()
    @Published var paywall = false
    @Published var account = false
}

/// Lokales Konto (ohne Server). Name + Zahlen-Kennung sorgen fuer einen einmaligen Namen.
final class AccountStore: ObservableObject {
    static let shared = AccountStore()
    static let adminEmail = "lluan.anonym@gmail.com"
    private static let codeKey = SymmetricKey(data: Data("fokus-tresor-pro-codes-v1".utf8))
    private let d = UserDefaults.standard

    @Published var loggedIn: Bool
    @Published var name: String
    @Published var tag: String
    @Published var email: String
    @Published var isAdmin: Bool
    @Published var proUntil: Double
    @Published var skPro = UserDefaults.standard.bool(forKey: "sk_pro") { didSet { UserDefaults.standard.set(skPro, forKey: "sk_pro") } }

    init() {
        let u = UserDefaults.standard
        loggedIn = u.bool(forKey: "acc_in")
        name = u.string(forKey: "acc_name") ?? ""
        tag = u.string(forKey: "acc_tag") ?? ""
        email = u.string(forKey: "acc_email") ?? ""
        isAdmin = u.bool(forKey: "acc_admin")
        proUntil = u.double(forKey: "acc_pro")
    }

    var isPro: Bool { isAdmin || proUntil > Date().timeIntervalSince1970 || skPro }
    var display: String { loggedIn && !name.isEmpty ? "\(name)#\(tag)" : "" }

    private func hash(_ pw: String, _ salt: String) -> String {
        SHA256.hash(data: Data((salt + pw).utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func signup(email e0: String, password: String, name n0: String) -> String? {
        let e = e0.trimmingCharacters(in: .whitespaces).lowercased()
        let n = n0.trimmingCharacters(in: .whitespaces)
        guard e.contains("@"), e.contains(".") else { return "Ungültige E-Mail" }
        guard password.count >= 8 else { return "Passwort: mindestens 8 Zeichen" }
        guard n.count >= 3, n.count <= 20 else { return "Name: 3 bis 20 Zeichen" }
        let salt = UUID().uuidString
        d.set(salt, forKey: "acc_salt"); d.set(hash(password, salt), forKey: "acc_hash")
        d.set(e, forKey: "acc_email"); d.set(n, forKey: "acc_name")
        if d.string(forKey: "acc_tag") == nil { d.set(String(format: "%04d", Int.random(in: 0...9999)), forKey: "acc_tag") }
        d.set(e == AccountStore.adminEmail, forKey: "acc_admin"); d.set(true, forKey: "acc_in")
        reload()
        return nil
    }

    func login(email e0: String, password: String) -> String? {
        let e = e0.trimmingCharacters(in: .whitespaces).lowercased()
        guard let salt = d.string(forKey: "acc_salt"), let h = d.string(forKey: "acc_hash"),
              d.string(forKey: "acc_email") == e, hash(password, salt) == h else { return "E-Mail oder Passwort falsch" }
        d.set(true, forKey: "acc_in")
        reload()
        return nil
    }

    func logout() { d.set(false, forKey: "acc_in"); reload() }

    private func reload() {
        loggedIn = d.bool(forKey: "acc_in"); name = d.string(forKey: "acc_name") ?? ""; tag = d.string(forKey: "acc_tag") ?? ""
        email = d.string(forKey: "acc_email") ?? ""; proUntil = d.double(forKey: "acc_pro")
        isAdmin = loggedIn && d.bool(forKey: "acc_admin")
    }

    // Pro-Codes: offline pruefbar (HMAC). Format TAGE-ZUFALL-SIGNATUR
    private func sign(_ p: String) -> String {
        HMAC<SHA256>.authenticationCode(for: Data(p.utf8), using: AccountStore.codeKey).prefix(3).map { String(format: "%02X", $0) }.joined()
    }
    func makeCode(days: Int) -> String {
        let a = String(format: "%03X", days), b = String(format: "%04X", Int.random(in: 0...0xFFFF))
        return "\(a)-\(b)-\(sign(a + b))"
    }
    func redeem(_ code: String) -> String? {
        let parts = code.uppercased().replacingOccurrences(of: " ", with: "").split(separator: "-").map(String.init)
        guard parts.count == 3, parts[0].count == 3, parts[1].count == 4, parts[2].count == 6,
              let days = Int(parts[0], radix: 16), days > 0, sign(parts[0] + parts[1]) == parts[2] else { return "Code ungültig" }
        var used = d.stringArray(forKey: "codes_used") ?? []
        guard !used.contains(parts[1] + parts[2]) else { return "Code wurde schon benutzt" }
        used.append(parts[1] + parts[2]); d.set(used, forKey: "codes_used")
        proUntil = max(Date().timeIntervalSince1970, proUntil) + Double(days) * 86400
        d.set(proUntil, forKey: "acc_pro")
        return nil
    }
}

/// In-App-Abos (StoreKit 2). Ohne App-Store-Produkte bleibt die Liste leer.
final class IAP: ObservableObject {
    static let shared = IAP()
    static let ids = ["com.fokus.tresor.pro.monthly", "com.fokus.tresor.pro.yearly"]
    @Published var products: [Product] = []
    @Published var message = ""
    init() {
        Task { [weak self] in
            for await r in StoreKit.Transaction.updates { await self?.handle(r) }
        }
    }
    @MainActor func load() async {
        products = ((try? await Product.products(for: IAP.ids)) ?? []).sorted { $0.price < $1.price }
        await refresh()
    }
    @MainActor func refresh() async {
        var on = false
        for await r in StoreKit.Transaction.currentEntitlements {
            if case .verified(let t) = r, IAP.ids.contains(t.productID), t.revocationDate == nil { on = true }
        }
        AccountStore.shared.skPro = on
    }
    @MainActor func buy(_ p: Product) async {
        do {
            let res = try await p.purchase()
            if case .success(let v) = res, case .verified(let t) = v { await t.finish(); await refresh() }
        } catch { message = "Kauf fehlgeschlagen" }
    }
    @MainActor func restore() async { try? await AppStore.sync(); await refresh() }
    private func handle(_ r: VerificationResult<StoreKit.Transaction>) async {
        if case .verified(let t) = r { await t.finish() }
        await refresh()
    }
}

struct ProLock: ViewModifier {
    @ObservedObject private var acc = AccountStore.shared
    func body(content: Content) -> some View {
        content
            .blur(radius: acc.isPro ? 0 : 6)
            .allowsHitTesting(acc.isPro)
            .overlay {
                if !acc.isPro {
                    Button { UIState.shared.paywall = true } label: {
                        Label("Pro", systemImage: "lock.fill").font(.subheadline.weight(.bold))
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(Color.white)).foregroundColor(.black)
                    }
                }
            }
    }
}
extension View { func proLocked() -> some View { modifier(ProLock()) } }

private func inputField(_ title: String, _ text: Binding<String>, secure: Bool = false) -> some View {
    Group {
        if secure { SecureField(title, text: text) } else { TextField(title, text: text) }
    }
    .textInputAutocapitalization(.never).autocorrectionDisabled()
    .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.07)))
}

struct AccountView: View {
    @ObservedObject private var acc = AccountStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var mode = 0
    @State private var name = ""
    @State private var email = ""
    @State private var pw = ""
    @State private var code = ""
    @State private var msg = ""
    @State private var newCode = ""
    @State private var days = 30

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 14) {
                    Text("Konto").font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading)
                    if acc.loggedIn { profile } else { form }
                    Button("Schließen") { dismiss() }.foregroundColor(.gray).padding(.top, 6)
                }
                .padding(20)
            }
        }
    }

    private var form: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Chip(title: "Registrieren", selected: mode == 0) { mode = 0; msg = "" }
                Chip(title: "Anmelden", selected: mode == 1) { mode = 1; msg = "" }
            }
            if mode == 0 { inputField("Name (3 bis 20 Zeichen)", $name) }
            inputField("E-Mail", $email)
            inputField("Passwort (mindestens 8 Zeichen)", $pw, secure: true)
            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.orange) }
            PrimaryButton(title: mode == 0 ? "Konto erstellen" : "Anmelden", icon: "person.fill") {
                let r = mode == 0 ? acc.signup(email: email, password: pw, name: name) : acc.login(email: email, password: pw)
                msg = r ?? ""
                if r == nil { pw = ""; Sound.shared.play(.success) }
            }
            Text(mode == 0 ? "Dein Name bekommt eine vierstellige Kennung, zum Beispiel Name#4821. So ist er einmalig. Das Konto liegt nur auf diesem Gerät." : "Anmelden geht nur auf dem Gerät, auf dem das Konto erstellt wurde.")
                .font(.footnote).foregroundColor(.gray)
        }
    }

    private var profile: some View {
        VStack(spacing: 12) {
            Card {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(acc.display).font(.title3.bold())
                        Spacer()
                        Text(acc.isAdmin ? "ADMIN" : (acc.isPro ? "PRO" : "FREE")).font(.caption.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(Capsule().fill(acc.isPro ? Color.white : Color.white.opacity(0.12)))
                            .foregroundColor(acc.isPro ? .black : .gray)
                    }
                    Text(acc.email).font(.footnote).foregroundColor(.gray)
                    if !acc.isAdmin && acc.proUntil > Date().timeIntervalSince1970 {
                        Text("Pro bis \(Date(timeIntervalSince1970: acc.proUntil).formatted(date: .abbreviated, time: .omitted))").font(.footnote).foregroundColor(Theme.cyan)
                    }
                }
            }
            if !acc.isPro {
                PrimaryButton(title: "Pro freischalten", icon: "star.fill") {
                    dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { UIState.shared.paywall = true }
                }
            }
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Pro-Code einlösen").bold()
                    inputField("Code", $code)
                    GhostButton(title: "Einlösen", icon: "checkmark", sound: .select) {
                        msg = acc.redeem(code) ?? "Pro aktiviert"; if msg == "Pro aktiviert" { code = ""; Sound.shared.play(.success) }
                    }
                    if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.gray) }
                }
            }
            if acc.isAdmin {
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Admin: Pro-Codes erzeugen").bold()
                        Stepper("Laufzeit: \(days) Tage", value: $days, in: 1...365)
                        GhostButton(title: "Code erzeugen", icon: "key.fill", sound: .select) { newCode = acc.makeCode(days: days) }
                        if !newCode.isEmpty {
                            HStack {
                                Text(newCode).font(.system(.body, design: .monospaced).weight(.bold))
                                Spacer()
                                ShareLink(item: "Dein Fokus-Tresor Pro-Code: \(newCode)") { Image(systemName: "square.and.arrow.up").padding(8) }
                            }
                        }
                    }
                }
            }
            GhostButton(title: "Abmelden", icon: "rectangle.portrait.and.arrow.right", sound: .select) { acc.logout() }
        }
    }
}

struct PaywallView: View {
    @ObservedObject private var acc = AccountStore.shared
    @ObservedObject private var iap = IAP.shared
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var msg = ""

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "star.circle.fill").font(.system(size: 64)).foregroundStyle(Theme.glow).padding(.top, 20)
                    Text("Fokus-Tresor Pro").font(.title.bold())
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            row("lock.shield.fill", "Harter Modus mit Bildschirmzeit")
                            row("chart.bar.fill", "Heatmap und Auswertung nach Kategorie")
                            row("square.and.arrow.up", "CSV-Export deiner Daten")
                            row("person.2.fill", "Unbegrenzt Freunde")
                            row("bolt.fill", "25 Prozent mehr XP")
                        }
                    }
                    if acc.isPro {
                        Label("Pro ist aktiv", systemImage: "checkmark.seal.fill").foregroundColor(Theme.cyan)
                    } else if iap.products.isEmpty {
                        Text("Das Abo wird mit dem Marktstart verfügbar. Mit einem Pro-Code kannst du Pro schon jetzt freischalten.")
                            .font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center)
                    } else {
                        ForEach(iap.products, id: \.id) { p in
                            PrimaryButton(title: "\(p.displayName): \(p.displayPrice)", icon: "star.fill") { Task { await iap.buy(p) } }
                        }
                        GhostButton(title: "Käufe wiederherstellen", icon: "arrow.clockwise", sound: .select) { Task { await iap.restore() } }
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Pro-Code").bold()
                            inputField("Code", $code)
                            GhostButton(title: "Einlösen", icon: "checkmark", sound: .select) {
                                msg = acc.redeem(code) ?? "Pro aktiviert"
                                if msg == "Pro aktiviert" { Sound.shared.play(.success); code = "" }
                            }
                            if !msg.isEmpty { Text(msg).font(.footnote).foregroundColor(.gray) }
                        }
                    }
                    if !iap.message.isEmpty { Text(iap.message).font(.footnote).foregroundColor(.orange) }
                    Button("Schließen") { dismiss() }.foregroundColor(.gray)
                }
                .padding(20)
            }
        }
        .task { await iap.load() }
    }

    private func row(_ icon: String, _ t: String) -> some View {
        HStack(spacing: 12) { Image(systemName: icon).frame(width: 24).foregroundColor(Theme.cyan); Text(t) }
    }
}

struct OnboardingView: View {
    var done: () -> Void
    @State private var page = 0
    private let pages: [(String, String, String)] = [
        ("lock.shield.fill", "Dein Handy im Tresor", "Platziere den Tresor per AR auf deinem Tisch und lege dein Handy hinein. Solange es dort liegt, läuft deine Fokuszeit."),
        ("flame.fill", "Serie, XP und Level", "Jeder Tag mit Fokus verlängert deine Serie. Sitzungen und Tagesziele bringen XP."),
        ("sparkles", "Orbs sammeln", "Über 1300 Meilensteine schalten einzigartige, wabbelnde Orbs frei, die du im Tresor öffnest."),
        ("person.crop.circle.fill", "Dein Konto", "Wähle einen einmaligen Namen für die Rangliste. Das geht auch später.")
    ]
    var body: some View {
        ZStack {
            BG()
            VStack(spacing: 12) {
                TabView(selection: $page) {
                    ForEach(0..<pages.count, id: \.self) { i in
                        VStack(spacing: 20) {
                            Spacer()
                            Image(systemName: pages[i].0).font(.system(size: 80)).foregroundStyle(Theme.glow)
                            Text(pages[i].1).font(.title.bold())
                            Text(pages[i].2).multilineTextAlignment(.center).foregroundColor(.gray).padding(.horizontal, 30)
                            Spacer()
                        }.tag(i)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                PrimaryButton(title: page == pages.count - 1 ? "Los geht's" : "Weiter", icon: "chevron.right") {
                    if page == pages.count - 1 { done() } else { withAnimation { page += 1 } }
                }.padding(.horizontal, 30)
                if page == pages.count - 1 {
                    GhostButton(title: "Konto erstellen", icon: "person.badge.plus", sound: .select) {
                        done(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { UIState.shared.account = true }
                    }.padding(.horizontal, 30)
                }
            }
            .padding(.bottom, 20)
        }
    }
}
