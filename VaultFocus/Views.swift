import SwiftUI

// MARK: - Start

struct HomeView: View {
    @EnvironmentObject var s: Store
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
                    ring.appear(0.08)
                    modeCard.appear(0.16)
                    lengthCard.appear(0.24)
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
            Image(systemName: "lock.shield.fill")
                .font(.title2)
                .foregroundStyle(Theme.glow)
                .frame(width: 46, height: 46)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.08)))
            VStack(alignment: .leading, spacing: 2) {
                Text("Fokus-Tresor").font(.title.bold())
                Text("Handy sperren. Zeit zurückgewinnen.").foregroundColor(.gray).font(.footnote)
            }
            Spacer()
            Text("🔥 \(s.streak)")
                .font(.headline)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Capsule().fill(Color.white.opacity(0.1)))
        }
    }

    private var ring: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color.blue.opacity(pulse ? 0.35 : 0.12), .clear], center: .center, startRadius: 20, endRadius: 150))
                .frame(width: 300, height: 300)
            GlowRing(progress: ringShown ? Double(s.today) / Double(max(1, s.goal)) : 0)
                .frame(width: 220, height: 220)
            VStack(spacing: 2) {
                Text("\(s.today)").font(.system(size: 64, weight: .bold, design: .rounded))
                Text("von \(s.goal) Min").foregroundColor(.gray)
                Text("◎ Heutiger Fokus").font(.caption).foregroundColor(.gray).padding(.top, 4)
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

    private var modeCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Handy-Lage").foregroundColor(.gray).font(.subheadline)
                HStack(spacing: 10) {
                    Chip(title: "Display unten", selected: !s.faceUp) { withAnimation(.spring()) { s.faceUp = false } }
                    Chip(title: "Display oben", selected: s.faceUp) { withAnimation(.spring()) { s.faceUp = true } }
                }
            }
        }
    }

    private var lengthCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Sitzungsdauer").foregroundColor(.gray).font(.subheadline)
                HStack(spacing: 8) {
                    ForEach(presets, id: \.self) { m in
                        Chip(title: "\(m) Min", selected: s.length == m) {
                            withAnimation(.spring()) { s.length = m; custom = false }
                        }
                    }
                }
                GhostButton(title: customTitle, icon: "slider.horizontal.3", sound: .select) {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { custom.toggle() }
                }
                if custom {
                    Stepper("\(s.length) Minuten", value: $s.length, in: 1...240)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
        }
    }

    private var customTitle: String {
        presets.contains(s.length) ? "Eigene Dauer" : "Eigene: \(s.length) Min"
    }

    private var rankCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack { Text("Rang").foregroundColor(.gray); Spacer(); Text(s.rank.name).bold() }
                GlowBar(progress: s.rank.progress)
                Text(s.rank.progress >= 1 ? "Höchster Rang erreicht" : "Noch \(max(0, s.rank.next - s.total)) Min bis zum nächsten Rang")
                    .font(.caption).foregroundColor(.gray)
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            Card { VStack(alignment: .leading) { Text("🔥"); Text("\(s.streak)").font(.title2.bold()); Text("Tage-Serie").foregroundColor(.gray).font(.caption) } }
            Card { VStack(alignment: .leading) { Text("🕐"); Text(fmt(s.total)).font(.title2.bold()); Text("Gesamtfokus").foregroundColor(.gray).font(.caption) } }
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
                    achievementsCard.appear(0.24)
                    totalsCard.appear(0.32)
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
        let a: [(String, String, Bool)] = [("⭐", "Erster Fokus", s.sessions.count >= 1), ("🔥", "3 Tage", s.best >= 3),
                                           ("🔥", "7 Tage", s.best >= 7), ("🔥", "30 Tage", s.best >= 30),
                                           ("✅", "10 Sitzungen", s.sessions.count >= 10), ("🏆", "Legende", s.total >= 3000)]
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Erfolge").bold()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(a, id: \.1) { x in
                            VStack {
                                Text(x.0).font(.title2)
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
    @State private var ask = false

    var body: some View {
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 14) {
                    Text("Einstellungen").font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading).appear(0)
                    goalCard.appear(0.08)
                    modeCard.appear(0.16)
                    feedbackCard.appear(0.24)
                    dangerCard.appear(0.32)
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
            VStack(alignment: .leading, spacing: 10) {
                Text("Handy-Lage im Tresor").bold()
                HStack(spacing: 10) {
                    Chip(title: "Display unten", selected: !s.faceUp) { withAnimation(.spring()) { s.faceUp = false } }
                    Chip(title: "Display oben", selected: s.faceUp) { withAnimation(.spring()) { s.faceUp = true } }
                }
                Text(s.faceUp
                     ? "Lege das Handy beim Start mit dem Display nach oben in den AR-Tresor. Hebst du es länger als 3 Sekunden an, scheitert die Sitzung."
                     : "Lege das Handy beim Start mit dem Display nach unten in den AR-Tresor. Hebst du es länger als 3 Sekunden an, scheitert die Sitzung.")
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
            }
        }
        .onChange(of: s.soundOn) { _ in Sound.shared.play(.select) }
    }

    private var dangerCard: some View {
        GhostButton(title: "Alle Daten löschen", icon: "trash", color: .red, sound: .warn) { ask = true }
    }
}
