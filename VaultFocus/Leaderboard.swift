import SwiftUI

struct LeaderboardView: View {
    @EnvironmentObject var s: Store
    @ObservedObject private var b = Backend.shared
    @State private var scope = 0
    @ObservedObject private var acc = AccountStore.shared
    @State private var friendCode = ""
    @State private var note = ""

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 14) {
                    Text("Rangliste").font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading).appear(0)
                    profileCard.appear(0.06)
                    if !acc.loggedIn {
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Einmaliger Name").bold()
                                Text("Erstelle ein Konto, um mit einem einmaligen Namen in der Rangliste zu erscheinen.").font(.footnote).foregroundColor(.gray)
                                GhostButton(title: "Konto erstellen", icon: "person.badge.plus", sound: .select) { UIState.shared.account = true }
                            }
                        }
                    }
                    HStack(spacing: 8) {
                        Chip(title: "Welt", selected: scope == 0) { withAnimation(.spring()) { scope = 0 } }
                        Chip(title: "Freunde", selected: scope == 1) { withAnimation(.spring()) { scope = 1 } }
                    }.appear(0.1)
                    if !b.configured { offlineCard.appear(0.14) } else { board }
                    if scope == 1 { addCard }
                }
                .padding(20)
            }
            .refreshable { await refresh() }
        }
        .task { await refresh() }
    }

    private func refresh() async {
        await b.sync(xp: s.xp, streak: s.streak, minutes: s.total, name: acc.display.isEmpty ? s.playerName : acc.display)
        await b.load()
        s.friendsAdded = max(s.friendsAdded, max(0, b.friends.count - 1))
    }

    private var profileCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "person.crop.circle.fill").font(.title).foregroundStyle(Theme.glow)
                    TextField("Dein Name", text: $s.playerName)
                        .font(.headline)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .onSubmit { Task { await refresh() } }
                        .onChange(of: s.playerName) { v in if v.count > 20 { s.playerName = String(v.prefix(20)) } }
                }
                HStack {
                    Label("Level \(s.level)", systemImage: "bolt.fill").foregroundColor(Theme.cyan)
                    Spacer()
                    Text("\(s.xp) XP").bold()
                    if let r = b.myRank { Text("Platz \(r)").foregroundColor(.gray) }
                }
                .font(.subheadline)
                if !b.myCode.isEmpty {
                    HStack {
                        Text("Freundescode").foregroundColor(.gray).font(.footnote)
                        Text(b.myCode).font(.system(.body, design: .monospaced).weight(.bold))
                        Spacer()
                        ShareLink(item: "Füge mich in Fokus-Tresor hinzu. Mein Freundescode: \(b.myCode)") {
                            Image(systemName: "square.and.arrow.up").padding(8)
                        }
                    }
                }
            }
        }
    }

    private var offlineCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                Label("Rangliste wird eingerichtet", systemImage: "antenna.radiowaves.left.and.right").bold()
                Text("Deine XP werden schon gesammelt und beim Verbinden automatisch übertragen. Dann siehst du hier die Top-Spieler der Welt und deine Freunde.")
                    .font(.footnote).foregroundColor(.gray)
            }
        }
    }

    @ViewBuilder private var board: some View {
        let list = scope == 0 ? b.world : b.friends
        VStack(spacing: 8) {
            if list.isEmpty {
                Text(b.loading ? "Lädt" : (scope == 0 ? "Noch keine Einträge." : "Noch keine Freunde. Füge unten einen Code hinzu."))
                    .font(.footnote).foregroundColor(.gray).padding(.vertical, 20)
            }
            ForEach(list) { e in row(e) }
            if scope == 0, let r = b.myRank, r > 50 {
                Text("Dein Rang weltweit: Platz \(r)").font(.footnote).foregroundColor(.gray).padding(.top, 4)
            }
            if !b.message.isEmpty { Text(b.message).font(.footnote).foregroundColor(.orange) }
        }
    }

    private func row(_ e: Entry) -> some View {
        let gold = [Color(red: 1, green: 0.82, blue: 0.25), Color(red: 0.8, green: 0.84, blue: 0.9), Color(red: 0.85, green: 0.55, blue: 0.3)]
        return HStack(spacing: 12) {
            ZStack {
                if e.rank <= 3 { Image(systemName: "crown.fill").foregroundColor(gold[e.rank - 1]) }
                else { Text("\(e.rank)").foregroundColor(.gray) }
            }.frame(width: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(e.name).font(.subheadline.weight(.semibold))
                Label("\(e.streak)", systemImage: "flame.fill").font(.caption).foregroundColor(.orange)
            }
            Spacer()
            Text("\(e.xp) XP").bold()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(e.me ? Theme.cyan.opacity(0.16) : Color.white.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(e.me ? Theme.cyan.opacity(0.6) : Color.white.opacity(0.06), lineWidth: 1))
    }

    private var addCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Freund hinzufügen").bold()
                TextField("Freundescode", text: $friendCode)
                    .textInputAutocapitalization(.characters).autocorrectionDisabled()
                    .padding(12).background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
                GhostButton(title: "Hinzufügen", icon: "person.badge.plus", sound: .select) {
                    if !AccountStore.shared.isPro && max(0, b.friends.count - 1) >= 3 {
                        note = "Mit Pro kannst du unbegrenzt Freunde hinzufügen."
                        UIState.shared.paywall = true
                        return
                    }
                    let c = friendCode
                    Task { note = await b.addFriend(c); if note == "Freund hinzugefügt" { friendCode = ""; s.friendsAdded = max(s.friendsAdded, max(0, b.friends.count - 1)) } }
                }
                if !note.isEmpty { Text(note).font(.footnote).foregroundColor(.gray) }
            }
        }
    }
}
