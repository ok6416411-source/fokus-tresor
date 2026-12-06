import SwiftUI

struct CollectionView: View {
    @EnvironmentObject var s: Store
    @State private var filter = 0
    @State private var detail: Milestone?
    @State private var opening = false

    var body: some View {
        let all = Milestones.all
        let got = all.filter { s.unlocked[$0.id] != nil }
        let list = filter == 0 ? got : got + all.filter { s.unlocked[$0.id] == nil }
        let open = s.unclaimed
        ZStack {
            BG()
            ScrollView {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Sammlung").font(.title2.bold())
                        Text("\(got.count) von \(all.count) Orbs").foregroundColor(.gray)
                        GlowBar(progress: Double(got.count) / Double(max(1, all.count)))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !open.isEmpty {
                        PrimaryButton(title: "Tresor öffnen (\(open.count))", icon: "lock.open.fill", sound: .open) { opening = true }
                    }
                    HStack(spacing: 8) {
                        Chip(title: "Freigeschaltet", selected: filter == 0) { withAnimation(.spring()) { filter = 0 } }
                        Chip(title: "Alle", selected: filter == 1) { withAnimation(.spring()) { filter = 1 } }
                    }
                    if list.isEmpty {
                        Text("Noch keine Orbs. Schließe eine Sitzung ab, um deinen ersten zu bekommen.")
                            .font(.footnote).foregroundColor(.gray).padding(.top, 20)
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 12) {
                        ForEach(list) { m in cell(m) }
                    }
                }
                .padding(20)
            }
        }
        .sheet(item: $detail) { m in OrbDetail(m: m) }
        .fullScreenCover(isPresented: $opening) { VaultOpen(items: open) { opening = false } }
    }

    private func cell(_ m: Milestone) -> some View {
        let has = s.unlocked[m.id] != nil
        return Button { detail = m } label: {
            VStack(spacing: 4) {
                ZStack {
                    if has { OrbView(spec: m.spec) }
                    else {
                        Circle().fill(Color.white.opacity(0.06)).padding(24)
                            .overlay(Image(systemName: "lock.fill").foregroundColor(.gray))
                    }
                }
                .frame(height: 100)
                Text(m.title).font(.caption2).lineLimit(2).multilineTextAlignment(.center)
                    .foregroundColor(has ? .white : .gray)
            }
        }
        .buttonStyle(.plain)
    }
}

struct OrbDetail: View {
    @EnvironmentObject var s: Store
    let m: Milestone

    var body: some View {
        let got = s.unlocked[m.id]
        let v = min(m.target, m.value(Stats(s)))
        ZStack {
            BG()
            VStack(spacing: 14) {
                Spacer()
                if got != nil {
                    OrbView(spec: m.spec, interactive: true).frame(width: 320, height: 320)
                    Text("Tippe und drücke den Orb").font(.caption).foregroundColor(.gray)
                } else {
                    Circle().fill(Color.white.opacity(0.06)).frame(width: 170, height: 170)
                        .overlay(Image(systemName: "lock.fill").font(.largeTitle).foregroundColor(.gray))
                }
                Text(m.rarityName).font(.caption.weight(.bold)).padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Capsule().fill(rarityColor(m.rarity).opacity(0.25))).foregroundColor(rarityColor(m.rarity))
                Text(m.title).font(.title2.bold()).multilineTextAlignment(.center)
                Text(m.detail).foregroundColor(.gray).multilineTextAlignment(.center)
                if let t = got {
                    Text("Freigeschaltet am \(Date(timeIntervalSince1970: t).formatted(date: .abbreviated, time: .omitted))")
                        .font(.footnote).foregroundColor(Theme.cyan)
                } else {
                    VStack(spacing: 6) {
                        GlowBar(progress: v / max(1, m.target)).padding(.horizontal, 40)
                        Text("\(Int(v)) / \(Int(m.target))").font(.footnote).foregroundColor(.gray)
                    }
                }
                Spacer()
            }
            .padding(24)
        }
    }
}

/// Tresor-Oeffnung: Ringe drehen sich, Bolzen fahren zurueck, Tuer teilt sich, der Orb steigt auf
struct VaultOpen: View {
    @EnvironmentObject var s: Store
    let items: [Milestone]
    var onDone: () -> Void
    @State private var idx = 0
    @State private var stage = 0
    @State private var rot = 0.0
    @State private var bolt = false
    @State private var split = false
    @State private var rise = false
    @State private var flash = 0.0

    private var cur: Milestone { items[min(idx, max(0, items.count - 1))] }

    var body: some View {
        ZStack {
            BG()
            if items.isEmpty { Color.clear.onAppear { onDone() } }
            else {
                Circle()
                    .fill(RadialGradient(colors: [rarityColor(cur.rarity).opacity(0.55), .clear], center: .center, startRadius: 5, endRadius: 220))
                    .frame(width: 440, height: 440)
                    .scaleEffect(split ? 1.4 : 0.2).opacity(split ? 1 : 0)
                OrbView(spec: cur.spec, interactive: stage >= 4)
                    .frame(width: 320, height: 320)
                    .scaleEffect(rise ? 1 : 0.1).offset(y: rise ? -40 : 50).opacity(rise ? 1 : 0)
                door.mask(alignment: .leading) { Rectangle().frame(width: 130, height: 260) }
                    .offset(x: split ? -190 : 0).opacity(split ? 0 : 1)
                door.mask(alignment: .trailing) { Rectangle().frame(width: 130, height: 260) }
                    .offset(x: split ? 190 : 0).opacity(split ? 0 : 1)
                VStack(spacing: 10) {
                    Spacer()
                    if stage >= 5 {
                        Text(cur.rarityName).font(.caption.weight(.bold)).padding(.horizontal, 12).padding(.vertical, 5)
                            .background(Capsule().fill(rarityColor(cur.rarity).opacity(0.25))).foregroundColor(rarityColor(cur.rarity))
                        Text(cur.title).font(.title2.bold()).multilineTextAlignment(.center)
                        Text(cur.detail).font(.footnote).foregroundColor(.gray).multilineTextAlignment(.center)
                        if items.count > 1 { Text("Orb \(idx + 1) von \(items.count)").font(.caption).foregroundColor(.gray) }
                        PrimaryButton(title: idx + 1 < items.count ? "Nächster Orb" : "Fertig", icon: "chevron.right") { next() }
                            .padding(.top, 6)
                    }
                }
                .padding(.horizontal, 30).padding(.bottom, 30)
                .transition(.opacity)
                Color.white.opacity(flash).ignoresSafeArea().allowsHitTesting(false)
            }
        }
        .onAppear { run() }
    }

    private var door: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 36, style: .continuous).fill(Color(white: 0.1))
            RoundedRectangle(cornerRadius: 36, style: .continuous).stroke(Theme.cyan.opacity(0.6), lineWidth: 3)
            ForEach(0..<8, id: \.self) { i in
                RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.7)).frame(width: 14, height: 34)
                    .offset(y: bolt ? -86 : -112).rotationEffect(.degrees(Double(i) * 45))
            }
            ForEach(0..<3, id: \.self) { k in
                Circle().stroke(Theme.cyan.opacity(0.55 - Double(k) * 0.12), style: StrokeStyle(lineWidth: 6, dash: [3, 12]))
                    .frame(width: CGFloat(190 - k * 48), height: CGFloat(190 - k * 48))
                    .rotationEffect(.degrees(rot * (k % 2 == 0 ? 1 : -1)))
            }
            Image(systemName: "lock.fill").font(.system(size: 38)).foregroundStyle(Theme.glow).rotationEffect(.degrees(rot * 0.2))
        }
        .frame(width: 260, height: 260)
    }

    private func after(_ sec: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + sec, execute: f) }

    private func run() {
        guard !items.isEmpty else { return }
        stage = 0; rot = 0; bolt = false; split = false; rise = false; flash = 0
        let k = idx
        Sound.shared.play(.place); Feedback.impact(.light)
        after(0.35) {
            guard k == idx else { return }
            withAnimation(.easeInOut(duration: 1.0)) { rot = 540 }
            for d in [0.0, 0.25, 0.5, 0.75] { after(d) { Sound.shared.play(.select); Feedback.impact(.rigid) } }
        }
        after(1.45) {
            guard k == idx else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { bolt = true }
            Sound.shared.play(.lock); Feedback.impact(.heavy)
        }
        after(1.95) {
            guard k == idx else { return }
            Sound.shared.play(.open); Feedback.impact(.heavy)
            withAnimation(.easeIn(duration: 0.12)) { flash = 1 }
            after(0.12) {
                withAnimation(.easeOut(duration: 0.8)) { flash = 0 }
                withAnimation(.easeOut(duration: 0.7)) { split = true }
            }
        }
        after(2.4) {
            guard k == idx else { return }
            stage = 4
            withAnimation(.spring(response: 0.9, dampingFraction: 0.55)) { rise = true }
            Sound.shared.play(.success); Feedback.notify(.success)
        }
        after(3.4) {
            guard k == idx else { return }
            withAnimation(.easeOut(duration: 0.4)) { stage = 5 }
        }
    }

    private func next() {
        s.claim([cur])
        if idx + 1 < items.count { idx += 1; run() } else { onDone() }
    }
}
