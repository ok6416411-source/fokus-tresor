import SwiftUI
import FamilyControls

// MARK: - Start

struct HomeView: View {
    @EnvironmentObject var s: Store
    @ObservedObject private var acc = AccountStore.shared
    @ObservedObject private var drv = Driving.shared
    @State private var car = false
    @State private var showStats = false
    @State private var vault = false
    @State private var custom = false
    @State private var pulse = false
    @State private var ringShown = false
    private let presets = [5, 15, 30, 60]

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header.appear(0)
                    streakHero.appear(0.04)
                    ring.appear(0.08)
                    lengthCard.appear(0.24)
                    tagCard.appear(0.28)
                    carCard.appear(0.3)
                    PrimaryButton(title: "Tresor öffnen", icon: "lock.open.fill", sound: .open) { vault = true }
                        .appear(0.32)
                    rankCard.appear(0.4)
                    statsRow.appear(0.48)
                }
                .padding(20)
            }
        }
        .fullScreenCover(isPresented: $vault) {
            VaultFlow(minutes: s.length).environmentObject(s)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Fokus-Tresor").font(.title.bold())
                Text("Handy sperren. Zeit zurückgewinnen.").foregroundColor(.gray).font(.footnote)
            }
            Spacer()
            if acc.isPro {
                Text(acc.isAdmin ? "ADMIN" : "PRO").font(.caption.weight(.bold))
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Capsule().fill(Color.white)).foregroundColor(.black)
            }
            Button { showStats = true } label: {
                Image(systemName: "chart.bar.fill").foregroundColor(Theme.cyan).padding(10).background(Circle().fill(Color.white.opacity(0.1)))
            }.buttonStyle(.plain)
            Label("\(s.xp)", systemImage: "bolt.fill").foregroundColor(Theme.cyan)
                .font(.headline)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Capsule().fill(Color.white.opacity(0.1)))
        }
        .sheet(isPresented: $showStats) { ZStack { BG(); ProgressTab() } }
    }

    private var streakHero: some View {
        let msg = s.today > 0 ? "Serie gesichert. Bis morgen!"
            : (s.streak > 0 ? "Starte heute eine Sitzung, sonst verfällt deine Serie von \(s.streak) Tagen." : "Starte deine erste Serie mit einer Sitzung heute.")
        return VStack(spacing: 14) {
            HStack(spacing: 16) {
                FlameView(size: 72, active: s.today > 0 || s.streak > 0)
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(s.streak)").font(.system(size: 58, weight: .heavy, design: .rounded))
                    Text(s.streak == 1 ? "Tag Serie" : "Tage Serie").font(.headline).foregroundColor(.orange)
                }
                Spacer()
            }
            HStack { ForEach(0..<7, id: \.self) { i in dayDot(6 - i) } }
            Text(msg).font(.footnote).foregroundColor(s.today == 0 && s.streak > 0 ? .orange : .gray).multilineTextAlignment(.center)
        }
        .padding(18).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LinearGradient(colors: [Color.orange.opacity(0.28), Color.red.opacity(0.10)], startPoint: .topLeading, endPoint: .bottomTrailing)))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.orange.opacity(0.5), lineWidth: 1.5))
    }

    private func dayDot(_ ago: Int) -> some View {
        let done = s.minutes(on: s.ago(ago)) > 0
        return VStack(spacing: 6) {
            ZStack {
                Circle().fill(done ? Color.orange : Color.white.opacity(0.08))
                if done { Image(systemName: "checkmark").font(.caption.bold()).foregroundColor(.black) }
            }
            .frame(width: 30, height: 30)
            .overlay(Circle().stroke(ago == 0 ? Color.white : Color.clear, lineWidth: 1.5))
            Text(s.ago(ago).formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundColor(.gray)
        }.frame(maxWidth: .infinity)
    }

    private var ring: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color.white.opacity(pulse ? 0.10 : 0.03), .clear], center: .center, startRadius: 20, endRadius: 150))
                .frame(width: 300, height: 300)
            GlowRing(progress: ringShown ? Double(s.today) / Double(max(1, s.goal)) : 0)
                .frame(width: 220, height: 220)
            VStack(spacing: 2) {
                Text("\(s.today)").font(.system(size: 64, weight: .bold, design: .rounded))
                Text("von \(s.goal) Min").foregroundColor(.gray)
                Label("Heutiger Fokus", systemImage: "scope").font(.caption).foregroundColor(.gray).padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) { pulse = true }
            withAnimation(.easeOut(duration: 1.0).delay(0.3)) { ringShown = true }
        }
        .onDisappear { ringShown = false }
    }

    private var lengthCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Sitzungsdauer in Minuten").foregroundColor(.gray).font(.subheadline)
                HStack(spacing: 8) {
                    ForEach(presets, id: \.self) { m in
                        Chip(title: "\(m)", selected: s.length == m) {
                            withAnimation(.spring()) { s.length = m; custom = false }
                        }
                    }
                    Chip(title: "Frei", selected: s.length == 0) { withAnimation(.spring()) { s.length = 0; custom = false } }
                }
                if s.length == 0 {
                    Text("Freemodus: Die Zeit läuft, bis du das Handy herausnimmst. Dafür gibt es weniger XP.")
                        .font(.footnote).foregroundColor(.gray)
                }
                GhostButton(title: customTitle, icon: "slider.horizontal.3", sound: .select) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { if s.length == 0 { s.length = 15 }; custom.toggle() }
                }
                if custom {
                    Stepper("\(s.length) Minuten", value: $s.length, in: 1...240)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }

    private var customTitle: String {
        (presets.contains(s.length) || s.length == 0) ? "Eigene Dauer" : "Eigene: \(s.length) Min"
    }

    private var tagCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Kategorie").foregroundColor(.gray).font(.subheadline)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Store.tags, id: \.0) { t in
                            Chip(title: t.0, selected: s.tag == t.0) { withAnimation(.spring()) { s.tag = t.0 } }.frame(width: 96)
                        }
                    }
                }
            }
        }
    }

    private var carCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Label(drv.driving ? "Fahrt erkannt" : "Im Auto?", systemImage: "car.fill").bold()
                Text("Der Fahrt-Modus braucht keinen Tresor. Das Handy bleibt in der Halterung, die Zeit läuft als Live-Aktivität. Es gibt weniger XP als im Tresor.")
                    .font(.footnote).foregroundColor(.gray)
                GhostButton(title: "Fahrt-Modus starten", icon: "play.fill", sound: .select) { car = true }
            }
        }
        .fullScreenCover(isPresented: $car) { VaultFlow(minutes: 0, car: true) }
        .onAppear { Driving.shared.start() }
    }

    private var rankCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Level \(s.level)").bold()
                    Text(s.rankName).foregroundColor(.gray)
                    Spacer()
                    Text("\(s.xp) XP").bold().foregroundColor(Theme.cyan)
                }
                GlowBar(progress: s.levelProgress)
                Text("Noch \(max(0, s.levelNext - s.xp)) XP bis Level \(s.level + 1)").font(.caption).foregroundColor(.gray)
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            Card { VStack(alignment: .leading) { Image(systemName: "flame.fill").foregroundColor(.orange); Text("\(s.streak)").font(.title2.bold()); Text("Tage-Serie").foregroundColor(.gray).font(.caption) } }
            Card { VStack(alignment: .leading) { Image(systemName: "clock.fill").foregroundColor(.cyan); Text(fmt(s.total)).font(.title2.bold()); Text("Gesamtfokus").foregroundColor(.gray).font(.caption) } }
        }
    }
}

// MARK: - Fortschritt

struct ProgressTab: View {
    @EnvironmentObject var s: Store
    @State private var barsShown = false

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 14) {
                    Text("Fortschritt").font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading).appear(0)
                    grid.appear(0.08)
                    weekCard.appear(0.16)
                    heatCard.proLocked().appear(0.2)
                    tagStatsCard.proLocked().appear(0.24)
                    achievementsCard.appear(0.28)
                    totalsCard.appear(0.32)
                    historyCard.appear(0.36)
                }
                .padding(20)
            }
        }
    }

    private var grid: some View {
        let items: [(String, String)] = [("HEUTE", fmt(s.today)), ("DIESE WOCHE", fmt(s.weekTotal)),
                                         ("AKTUELLE SERIE", "\(s.streak) Tage"), ("BESTE SERIE", "\(s.best) Tage")]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(items, id: \.0) { i in
                Card {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(i.0).font(.caption).foregroundColor(.gray)
                        Text(i.1).font(.title3.bold())
                    }
                }
            }
        }
    }

    private var weekCard: some View {
        let mx = max(1, s.week.map { $0.1 }.max() ?? 1)
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Diese Woche").bold()
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(s.week.enumerated()), id: \.offset) { _, w in
                        VStack {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Theme.glow)
                                .frame(height: barsShown ? max(4, CGFloat(w.1) / CGFloat(mx) * 90) : 4)
                            Text(w.0).font(.caption2).foregroundColor(.gray)
                        }
                    }
                }
                .frame(height: 120, alignment: .bottom)
            }
        }
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.75).delay(0.35)) { barsShown = true } }
        .onDisappear { barsShown = false }
    }

    private var achievementsCard: some View {
        let a: [(String, String, Bool)] = [("star.fill", "Erster Fokus", s.sessions.count >= 1), ("flame.fill", "3 Tage", s.best >= 3),
                                           ("flame.fill", "7 Tage", s.best >= 7), ("flame.fill", "30 Tage", s.best >= 30),
                                           ("checkmark.seal.fill", "10 Sitzungen", s.sessions.count >= 10), ("trophy.fill", "Legende", s.total >= 3000)]
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Erfolge").bold()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(a, id: \.1) { x in
                            VStack {
                                Image(systemName: x.0).font(.title3)
                                    .frame(width: 54, height: 54)
                                    .background(Circle().fill(x.2 ? AnyShapeStyle(Theme.glow) : AnyShapeStyle(Color.white.opacity(0.1))))
                                Text(x.1).font(.caption2)
                            }
                            .opacity(x.2 ? 1 : 0.4)
                        }
                    }
                }
            }
        }
    }

    private var heatCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Letzte 5 Wochen").bold()
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(Array((0..<35).reversed()), id: \.self) { i in
                        let m = s.minutes(on: s.ago(i))
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(m == 0 ? Color.white.opacity(0.06) : Theme.cyan.opacity(0.25 + 0.75 * min(1, Double(m) / Double(max(1, s.goal)))))
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(i == 0 ? Color.white : Color.clear, lineWidth: 1.5))
                    }
                }
                Text("Je heller, desto näher am Tagesziel. Weißer Rand: heute.").font(.caption).foregroundColor(.gray)
            }
        }
    }

    private var tagStatsCard: some View {
        let mx = max(1, s.tagTotals.map { $0.1 }.max() ?? 1)
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Nach Kategorie").bold()
                ForEach(Store.tags, id: \.0) { t in
                    let m = s.tagTotals.first(where: { $0.0 == t.0 })?.1 ?? 0
                    HStack(spacing: 10) {
                        Image(systemName: t.1).frame(width: 22).foregroundColor(Theme.cyan)
                        Text(t.0).font(.subheadline).frame(width: 78, alignment: .leading)
                        GeometryReader { g in
                            Capsule().fill(Theme.glow).frame(width: max(4, g.size.width * CGFloat(m) / CGFloat(mx)))
                        }.frame(height: 8)
                        Text(fmt(m)).font(.caption).foregroundColor(.gray).frame(width: 56, alignment: .trailing)
                    }
                }
            }
        }
    }

    private var historyCard: some View {
        let items = Array(Array(s.sessions.enumerated()).reversed().prefix(10))
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Verlauf").bold()
                if items.isEmpty { Text("Noch keine Sitzungen.").font(.footnote).foregroundColor(.gray) }
                ForEach(items, id: \.offset) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(item.element.minutes) Min, \(item.element.tag ?? "Sonstiges")").font(.subheadline)
                            Text(item.element.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundColor(.gray)
                        }
                        Spacer()
                        Button {
                            withAnimation { s.delete(at: item.offset) }
                            Sound.shared.play(.warn); Feedback.notify(.warning)
                        } label: { Image(systemName: "trash").foregroundColor(Color.red.opacity(0.8)).padding(8) }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var totalsCard: some View {
        Card {
            VStack(spacing: 10) {
                row("Gesamte Fokuszeit", fmt(s.total))
                row("Abgeschlossene Sitzungen", "\(s.sessions.count)")
                row("Längste Sitzung", fmt(s.longest))
                row("Ø Sitzung", fmt(s.avg))
            }
        }
    }

    private func row(_ a: String, _ b: String) -> some View {
        HStack { Text(a); Spacer(); Text(b).bold() }
    }
}

// MARK: - Einstellungen

struct SettingsView: View {
    @EnvironmentObject var s: Store
    @ObservedObject private var st = ScreenTime.shared
    @ObservedObject private var acc = AccountStore.shared
    @State private var showPrivacy = false
    @AppStorage("sound_force") private var soundForce = false
    @State private var showPicker = false
    @State private var ask = false

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 14) {
                    Text("Einstellungen").font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading).appear(0)
                    accountCard.appear(0.04)
                    goalCard.appear(0.08)
                    reminderCard.appear(0.12)
                    graceCard.appear(0.16)
                    hardCard.appear(0.18)
                    modeCard.appear(0.2)
                    feedbackCard.appear(0.24)
                    exportCard.proLocked().appear(0.28)
                    dangerCard.appear(0.32)
                    aboutCard.appear(0.36)
                }
                .padding(20)
            }
        }
        .confirmationDialog("Wirklich alles löschen?", isPresented: $ask, titleVisibility: .visible) {
            Button("Löschen", role: .destructive) {
                s.reset()
                Sound.shared.play(.fail)
                Feedback.notify(.warning)
            }
            Button("Abbrechen", role: .cancel) {}
        }
    }

    private var goalCard: some View {
        Card {
            Stepper("Tagesziel: \(s.goal) Min", value: $s.goal, in: 5...600, step: 5)
        }
    }

    private var modeCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                Text("So funktioniert der Tresor").bold()
                Text("Platziere den Tresor per AR auf deinem Tisch und lege das Handy hinein. Display oben oder unten ist egal. Die App prüft dauerhaft, ob das Handy am Tresor liegt. Verlässt es den Tresor länger als \(s.grace) Sekunden, scheitert die Sitzung.")
                    .font(.footnote).foregroundColor(.gray)
                Text("Am Ende bekommst du eine Benachrichtigung.")
                    .font(.footnote).foregroundColor(.gray)
            }
        }
    }

    private var feedbackCard: some View {
        Card {
            VStack(spacing: 6) {
                Toggle("Sounds", isOn: $s.soundOn).tint(Theme.cyan)
                Toggle("Vibration", isOn: $s.hapticOn).tint(Theme.cyan)
                Toggle("Sounds auch im Stumm-Modus", isOn: $soundForce).tint(Theme.cyan)
                    .onChange(of: soundForce) { _ in Sound.shared.applyCategory() }
                Toggle("Erinnerung alle 1,5 Std bis zum Tagesziel", isOn: $s.remindOn).tint(Theme.cyan)
            }
        }
        .onChange(of: s.soundOn) { _ in Sound.shared.play(.select) }
    }

    private var reminderCard: some View {
        Card {
            VStack(spacing: 8) {
                Stepper("Erinnerungen ab \(s.remindStart) Uhr", value: $s.remindStart, in: 5...20)
                Stepper("Erinnerungen bis \(s.remindEnd) Uhr", value: $s.remindEnd, in: 12...23)
            }
        }
    }

    private var hardCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Toggle("Harter Modus", isOn: Binding(
                    get: { s.hardMode },
                    set: { v in
                        if v && !AccountStore.shared.isPro { UIState.shared.paywall = true; return }
                        s.hardMode = v
                        if v { Task { _ = await st.authorize() } }
                    })).tint(Theme.cyan)
                Text(st.authorized
                     ? "Die gewählten Apps werden während einer Sitzung gesperrt. Die Zeit läuft im Hintergrund weiter und erscheint als Live-Aktivität."
                     : "Verlässt du die App während einer Sitzung länger als 15 Sekunden, scheitert sie. Die Zeit erscheint als Live-Aktivität auf dem Sperrbildschirm und in der Dynamic Island.")
                    .font(.footnote).foregroundColor(.gray)
                if !s.hardMode {
                    Text("Ohne harten Modus kannst du die App verlassen. Die Zeit läuft weiter, und zurück in der App hast du 45 Sekunden, das Handy wieder in den Tresor zu legen.")
                        .font(.footnote).foregroundColor(.gray)
                }
                if s.hardMode && st.authorized {
                    GhostButton(title: st.hasSelection ? "Apps ändern" : "Apps auswählen", icon: "apps.iphone", sound: .select) { showPicker = true }
                }
            }
        }
        .familyActivityPicker(isPresented: $showPicker, selection: $st.selection)
    }

    private var graceCard: some View {
        Card { Stepper("Toleranz beim Anheben: \(s.grace) s", value: $s.grace, in: 2...15) }
    }

    private var exportCard: some View {
        ShareLink(item: s.csv) {
            Label("Daten exportieren (CSV)", systemImage: "square.and.arrow.up")
                .font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(Capsule().fill(Color.white.opacity(0.08))).foregroundColor(.white)
        }
    }

    private var accountCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(acc.loggedIn ? acc.display : "Nicht angemeldet", systemImage: "person.crop.circle.fill").bold()
                    Spacer()
                    Text(acc.isAdmin ? "ADMIN" : (acc.isPro ? "PRO" : "FREE")).font(.caption.weight(.bold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(acc.isPro ? Color.white : Color.white.opacity(0.12)))
                        .foregroundColor(acc.isPro ? .black : .gray)
                }
                GhostButton(title: acc.loggedIn ? "Konto verwalten" : "Konto erstellen", icon: "person.fill", sound: .select) { UIState.shared.account = true }
                if !acc.isPro { GhostButton(title: "Pro freischalten", icon: "star.fill", sound: .select) { UIState.shared.paywall = true } }
            }
        }
    }

    private var aboutCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Fokus-Tresor").bold()
                Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")").font(.footnote).foregroundColor(.gray)
                GhostButton(title: "Datenschutz", icon: "hand.raised.fill", sound: .select) { showPrivacy = true }
            }
        }
        .sheet(isPresented: $showPrivacy) {
            ZStack {
                BG()
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Datenschutz").font(.title2.bold())
                        Text("Deine Sitzungen, XP, Orbs und Einstellungen liegen auf deinem Gerät. Dein Konto (E-Mail, Passwort-Hash) wird nur lokal gespeichert.")
                        Text("Für die Rangliste werden dein Anzeigename, XP, Serie und Fokusminuten an unseren Server übertragen. Freunde sehen diese Werte. Es gibt keine Werbung und kein Tracking.")
                        Text("Kamera und Bewegungssensoren werden nur für den Tresor und den Fahrt-Modus verwendet. Die Bilder verlassen dein Gerät nicht.")
                        Button("Schließen") { showPrivacy = false }.foregroundColor(.gray)
                    }.padding(20).foregroundColor(.gray)
                }
            }
        }
    }

    private var dangerCard: some View {
        GhostButton(title: "Alle Daten löschen", icon: "trash", color: .red, sound: .warn) { ask = true }
    }
}
