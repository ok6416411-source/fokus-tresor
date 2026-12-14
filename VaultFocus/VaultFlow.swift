import SwiftUI
import RealityKit
import ARKit
import CoreMotion
import UserNotifications

// MARK: - AR-Tresor

enum VDim { static let w: Float = 0.12, h: Float = 0.09, d: Float = 0.20 }

/// Tresor-Box im PhoneVault-Stil: klare weiße Kanten, leicht durchsichtige Flächen, Schloss an der Rückwand, Deckel schließt beim Versiegeln
func makeVault() -> ModelEntity {
    let w = VDim.w, h = VDim.h, d = VDim.d, t: Float = 0.0032
    // Transparenz muss bei RealityKit ueber blending gesetzt werden, die Farb-Alpha allein wird ignoriert
    func white(_ a: CGFloat) -> UnlitMaterial {
        var m = UnlitMaterial(color: UIColor.white)
        if a < 0.99 { m.blending = .transparent(opacity: .init(floatLiteral: Float(a))) }
        return m
    }
    let root = ModelEntity(mesh: MeshResource.generateBox(size: [w, h, d], cornerRadius: 0.003), materials: [white(0.07)])
    func add(_ name: String, _ mesh: MeshResource, _ mat: RealityKit.Material, _ p: SIMD3<Float>, to parent: Entity? = nil) {
        let e = ModelEntity(mesh: mesh, materials: [mat]); e.name = name; e.position = p
        (parent ?? root).addChild(e)
    }
    // Kontaktschatten und Boden
    var shadowMat = UnlitMaterial(color: UIColor.black)
    shadowMat.blending = .transparent(opacity: .init(floatLiteral: 0.22))
    add("shadow", MeshResource.generateBox(size: [w + 0.03, 0.0004, d + 0.03]), shadowMat, [0, -h / 2 + 0.0002, 0])
    add("floor", MeshResource.generateBox(size: [w - 0.004, 0.0008, d - 0.004]), white(0.10), [0, -h / 2 + 0.001, 0])
    // zwölf Kanten, leicht abgerundet
    for a: Float in [-1, 1] { for b: Float in [-1, 1] {
        add("e", MeshResource.generateBox(size: [w + t, t, t], cornerRadius: t / 2), white(0.95), [0, a * h / 2, b * d / 2])
        add("e", MeshResource.generateBox(size: [t, h + t, t], cornerRadius: t / 2), white(0.95), [a * w / 2, 0, b * d / 2])
        add("e", MeshResource.generateBox(size: [t, t, d + t], cornerRadius: t / 2), white(0.95), [a * w / 2, b * h / 2, 0])
    } }
    // Innenkante am Boden
    let ins: Float = 0.01
    for s: Float in [-1, 1] {
        add("in", MeshResource.generateBox(size: [w - 2 * ins, 0.0016, 0.0016]), white(0.45), [0, -h / 2 + 0.002, s * (d / 2 - ins)])
        add("in", MeshResource.generateBox(size: [0.0016, 0.0016, d - 2 * ins]), white(0.45), [s * (w / 2 - ins), -h / 2 + 0.002, 0])
    }
    // Schloss an der Rückwand
    let lock = Entity(); lock.name = "lock"; lock.position = [0, h * 0.10, -d / 2 + 0.004]
    root.addChild(lock)
    add("lb", MeshResource.generateBox(size: [0.026, 0.020, 0.003], cornerRadius: 0.004), white(0.92), [0, -0.004, 0], to: lock)
    add("lk", MeshResource.generateBox(size: [0.004, 0.007, 0.0035]), UnlitMaterial(color: UIColor(white: 0.1, alpha: 1)), [0, -0.004, 0.0004], to: lock)
    add("ls1", MeshResource.generateBox(size: [0.0036, 0.011, 0.003], cornerRadius: 0.0012), white(0.92), [-0.0075, 0.0095, 0], to: lock)
    add("ls2", MeshResource.generateBox(size: [0.0036, 0.011, 0.003], cornerRadius: 0.0012), white(0.92), [0.0075, 0.0095, 0], to: lock)
    add("ls3", MeshResource.generateBox(size: [0.0186, 0.0036, 0.003], cornerRadius: 0.0012), white(0.92), [0, 0.0148, 0], to: lock)
    // Deckel, schwebt offen und schließt beim Versiegeln
    let lid = Entity(); lid.name = "lid"; lid.position = [0, h / 2 + 0.12, 0]
    let plate = ModelEntity(mesh: MeshResource.generateBox(size: [w, 0.0015, d]), materials: [white(0.16)])
    lid.addChild(plate)
    root.addChild(lid)
    root.position.y = h / 2
    root.collision = CollisionComponent(shapes: [.generateBox(size: [w, h, d])])
    return root
}

final class ARInfo: ObservableObject {
    @Published var placed = false
    @Published var inside = false
    @Published var tracking = false
    var lastInside = false
    var screenAnchor = UnitPoint.center
}

struct ARBox: UIViewRepresentable {
    @Binding var placed: Bool
    var resetID: Int
    var info: ARInfo
    var sealed: Bool = false

    func makeCoordinator() -> Coord { Coord(self) }

    func makeUIView(context: Context) -> ARView {
        let v = ARView(frame: .zero)
        let c = ARWorldTrackingConfiguration(); c.planeDetection = [.horizontal]; v.session.run(c)
        v.session.delegate = context.coordinator
        let o = ARCoachingOverlayView(); o.session = v.session; o.goal = .horizontalPlane
        o.autoresizingMask = [.flexibleWidth, .flexibleHeight]; v.addSubview(o)
        v.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coord.tap(_:))))
        context.coordinator.view = v
        return v
    }

    func updateUIView(_ v: ARView, context: Context) {
        let c = context.coordinator
        c.p = self
        if c.lastReset != resetID {
            c.lastReset = resetID
            if let a = c.anchor { v.scene.removeAnchor(a); c.anchor = nil }
            c.vault = nil; c.placed = false; c.parts = [:]; c.sealedNow = false
            info.placed = false; info.inside = false; info.tracking = false; info.lastInside = false
        }
        c.setSealed(sealed)
    }

    static func dismantleUIView(_ v: ARView, coordinator: Coord) { v.session.pause() }

    final class Coord: NSObject, ARSessionDelegate {
        var vault: ModelEntity?
        var p: ARBox
        weak var view: ARView?
        var placed = false
        var anchor: AnchorEntity?
        var lastReset = 0
        var parts: [String: Entity] = [:]
        var sealedNow = false
        init(_ p: ARBox) { self.p = p }

        // Dauerhafte Prüfung: liegt das Handy (Kamera) am platzierten Tresor?
        func session(_ session: ARSession, didUpdate frame: ARFrame) {
            guard let m = vault else { return }
            let t = frame.camera.transform.columns.3
            let vp = m.position(relativeTo: nil)
            let sc = max(0.5, m.scale(relativeTo: nil).x)
            let dx = t.x - vp.x, dz = t.z - vp.z, dy = t.y - (vp.y - VDim.h / 2 * sc)
            let inside = (dx * dx + dz * dz).squareRoot() < 0.16 * sc && dy > -0.06 && dy < 0.14
            var tracking = false
            if case .normal = frame.camera.trackingState { tracking = true }
            if let v = view, v.bounds.width > 0, let pt = v.project(vp) {
                p.info.screenAnchor = UnitPoint(x: min(1, max(0, pt.x / v.bounds.width)), y: min(1, max(0, pt.y / v.bounds.height)))
            }
            if tracking { p.info.lastInside = inside }
            if p.info.inside != inside || p.info.tracking != tracking { p.info.inside = inside; p.info.tracking = tracking }
        }

        func setSealed(_ s: Bool) {
            guard s != sealedNow, let lid = parts["lid"], let m = vault else { return }
            sealedNow = s
            let y: Float = s ? VDim.h / 2 + 0.0008 : VDim.h / 2 + 0.12
            lid.move(to: RealityKit.Transform(scale: [1, 1, 1], rotation: lid.orientation, translation: [0, y, 0]),
                     relativeTo: m, duration: s ? 0.45 : 0.6, timingFunction: s ? .easeIn : .easeOut)
            if s {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                    Feedback.impact(.heavy)
                    Sound.shared.play(.seal)
                    if let lk = self.parts["lock"] {
                        lk.move(to: RealityKit.Transform(scale: [1.3, 1.3, 1.3], rotation: lk.orientation, translation: lk.position), relativeTo: lk.parent, duration: 0.15, timingFunction: .easeOut)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            lk.move(to: RealityKit.Transform(scale: [1, 1, 1], rotation: lk.orientation, translation: lk.position), relativeTo: lk.parent, duration: 0.25, timingFunction: .easeInOut)
                        }
                    }
                }
            }
        }

        @objc func tap(_ g: UITapGestureRecognizer) {
            guard let v = view, !placed,
                  let r = v.raycast(from: g.location(in: v), allowing: .estimatedPlane, alignment: .horizontal).first else { return }
            let a = AnchorEntity(world: r.worldTransform)
            let m = makeVault()
            let target = m.position
            m.scale = [0.01, 0.01, 0.01]
            a.addChild(m)
            v.scene.addAnchor(a)
            // Reinpoppen: Tresor wächst aus dem Nichts auf Normalgröße
            m.move(to: RealityKit.Transform(scale: [1, 1, 1], rotation: m.orientation, translation: target),
                   relativeTo: m.parent, duration: 0.45, timingFunction: .easeOut)
            // Aufbau-Animation: Teile erscheinen nacheinander
            for (i, ch) in m.children.enumerated() {
                parts[ch.name] = ch
                let target = ch.transform
                ch.scale = [0.001, 0.001, 0.001]
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.04 * Double(i)) {
                    ch.move(to: target, relativeTo: m, duration: 0.3, timingFunction: .easeOut)
                }
            }
            v.installGestures([.translation, .rotation, .scale], for: m)
            anchor = a
            vault = m
            placed = true
            Sound.shared.play(.place)
            Feedback.impact(.medium)
            DispatchQueue.main.async { self.p.placed = true; self.p.info.placed = true }
        }
    }
}

// MARK: - Ablauf einer Sitzung

struct VaultFlow: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    let minutes: Int
    var car = false

    enum Phase { case place, wait, run, ok, fail }

    @State private var phase = Phase.place
    @State private var placed = false
    @State private var resetID = 0
    @State private var end = Date()
    @State private var left = 0
    @StateObject private var info = ARInfo()
    @State private var z = 0.0
    @State private var diving = false
    @State private var flash = 0.0
    @State private var diveAnchor = UnitPoint.center
    @State private var shock = true
    @State private var reward = Reward()
    @State private var newOrbs: [Milestone] = []
    @State private var showOpen = false
    @State private var lastActive = Date.distantPast
    @State private var leftAt: Date?
    @Environment(\.scenePhase) private var scenePhase
    @State private var doneMinutes = 0
    @State private var startedAt = Date()
    private var free: Bool { minutes == 0 }
    @State private var inPlace = false
    @State private var upSince: Date?
    @State private var liftLeft = 3
    @State private var pulse = false
    @State private var askCancel = false
    @State private var mm = CMMotionManager()
    private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var swap: AnyTransition {
        .asymmetric(insertion: .scale(scale: 0.9).combined(with: .opacity),
                    removal: .opacity.combined(with: .scale(scale: 1.06)))
    }

    var body: some View {
        ZStack {
            BG()
            if !car {
            ARBox(placed: $placed, resetID: resetID, info: info, sealed: diving || phase != .place).ignoresSafeArea()
                .scaleEffect(diving ? 2.4 : 1, anchor: diveAnchor)
                .blur(radius: diving ? 8 : 0)
                .animation(.easeIn(duration: 1.0), value: diving)
                .opacity(phase == .place ? 1 : 0).allowsHitTesting(phase == .place)
            }
            if phase != .place || diving {
                Tunnel(speed: phase == .place ? 1.3 : 0.07, strength: phase == .place ? 1 : 0.18).transition(.opacity)
            }
            content
            if phase == .ok { Confetti() }
            Color.white.opacity(flash).ignoresSafeArea().allowsHitTesting(false)
        }
        .onAppear {
            if car { startCar() }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { pulse = true }
            mm.deviceMotionUpdateInterval = 0.2
            mm.startDeviceMotionUpdates(to: .main) { m, _ in z = m?.gravity.z ?? 0 }
        }
        .onChange(of: info.inside) { _ in tryDive() }
        .fullScreenCover(isPresented: $showOpen) { VaultOpen(items: newOrbs) { showOpen = false; dismiss() } }
        .onChange(of: scenePhase) { p in
            let strict = store.hardMode && !UserDefaults.standard.bool(forKey: "stOK")
            if p == .background && phase == .run && strict && !car {
                leftAt = Date()
                let c = UNMutableNotificationContent()
                c.title = "Zurück in den Tresor"
                c.body = "Deine Sitzung scheitert in 15 Sekunden."
                c.sound = .default
                UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "away", content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
            }
            if p == .active {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["away"])
                if let l = leftAt {
                    leftAt = nil
                    let running = free || end > Date()
                    if phase == .run && running && Date().timeIntervalSince(l) > 15 {
                        if free { finishFree() } else { finish(false) }
                        return
                    }
                }
                lastActive = Date(); upSince = nil
            }
        }
        .onReceive(tick) { _ in step() }
        .onChange(of: inPlace) { v in
            if v { shock = false; DispatchQueue.main.async { withAnimation(.easeOut(duration: 0.9)) { shock = true } } }
        }
        .onDisappear {
            Live.stop(); Task { @MainActor in ScreenTime.shared.unblock() }
            mm.stopDeviceMotionUpdates()
            UIApplication.shared.isIdleTimerDisabled = false
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["end"])
        }
        .confirmationDialog("Sitzung wirklich abbrechen?", isPresented: $askCancel, titleVisibility: .visible) {
            Button("Sitzung abbrechen", role: .destructive) { dismiss() }
            Button("Weiter fokussieren", role: .cancel) {}
        }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .place:
            placeView.transition(.opacity)
        case .wait:
            ringView("Lege dein Handy in den Tresor. Display oben oder unten ist egal.",
                     free ? "0:00" : "\(minutes):00", 0, "lock.open.fill", tint: nil)
                .transition(swap)
        case .run:
            ringView(free ? (inPlace ? (car ? "Fahrt-Modus: Handy in der Halterung lassen. Beende die Fahrt am Ziel." : "Freemodus: Die Zeit läuft. Nimm dein Handy heraus, um zu beenden.") : "Sitzung endet in \(liftLeft) s")
                          : (inPlace ? "Tresor verschlossen" : "Leg das Handy zurück! Noch \(liftLeft) s"),
                     String(format: "%d:%02d", left / 60, left % 60),
                     free ? Double(left % 60) / 60 : 1 - Double(left) / Double(max(1, minutes * 60)),
                     inPlace ? "lock.fill" : "exclamationmark.triangle.fill",
                     tint: inPlace ? nil : Color.orange)
                .transition(swap)
        case .ok:
            okView.transition(swap)
        case .fail:
            failView.transition(swap)
        }
    }

    // MARK: Phasen

    private var placeView: some View {
        ZStack {
            VStack(spacing: 12) {
                Text(placed ? "Fokuszone platziert\nVerschieben, zoomen, drehen. Lege dann dein Handy in den Tresor, um einzutauchen." : "Tippe auf den Tisch, um den Tresor zu platzieren")
                    .multilineTextAlignment(.center)
                    .padding()
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .padding(.top, 60)
                Spacer()
                if placed {
                    GhostButton(title: "Neu platzieren", icon: "arrow.counterclockwise", sound: .select) {
                        placed = false
                        diving = false
                        resetID += 1
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                Button("Abbrechen") { Sound.shared.play(.tap); dismiss() }
                    .foregroundColor(.white)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 24)
                    .contentShape(Rectangle())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
            .animation(.spring(response: 0.45, dampingFraction: 0.8), value: placed)
            .opacity(diving ? 0 : 1)
            .animation(.easeOut(duration: 0.3), value: diving)
        }
    }

    private var previewXP: Int {
        let base = free ? max(1, left / 60) : 10 + minutes * 3
        return AccountStore.shared.isPro ? Int(Double(base) * 1.25) : base
    }

    private func dial(progress: Double, accent: Color) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [accent.opacity(pulse ? 0.22 : 0.07), .clear], center: .center, startRadius: 40, endRadius: 200))
                .frame(width: 400, height: 400)
            TimelineView(.animation) { tl in
                Canvas { ctx, size in
                    let c = CGPoint(x: size.width / 2, y: size.height / 2)
                    let R = min(size.width, size.height) / 2 - 6
                    for i in 0..<60 {
                        let a = Double(i) / 60 * 2 * Double.pi - Double.pi / 2
                        let long = i % 5 == 0
                        let r1 = R - (long ? 22 : 13)
                        var p = Path()
                        p.move(to: CGPoint(x: c.x + CGFloat(cos(a)) * r1, y: c.y + CGFloat(sin(a)) * r1))
                        p.addLine(to: CGPoint(x: c.x + CGFloat(cos(a)) * R, y: c.y + CGFloat(sin(a)) * R))
                        let lit = Double(i) / 60 < progress
                        ctx.stroke(p, with: .color(lit ? accent : Color.white.opacity(long ? 0.35 : 0.16)),
                                   style: StrokeStyle(lineWidth: long ? 3 : 2, lineCap: .round))
                    }
                    let sa = tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60) / 60 * 2 * Double.pi - Double.pi / 2
                    let sp = CGPoint(x: c.x + CGFloat(cos(sa)) * (R - 34), y: c.y + CGFloat(sin(sa)) * (R - 34))
                    ctx.fill(Path(ellipseIn: CGRect(x: sp.x - 4, y: sp.y - 4, width: 8, height: 8)), with: .color(Color.white.opacity(0.9)))
                }
            }
            .frame(width: 300, height: 300)
            Circle().stroke(Color.white.opacity(0.08), lineWidth: 1).frame(width: 214, height: 214)
            Circle().stroke(accent, lineWidth: 2).frame(width: 250, height: 250)
                .scaleEffect(shock ? 1.6 : 0.8).opacity(shock ? 0 : 0.9)
        }
    }

    private func ringView(_ text: String, _ time: String, _ progress: Double, _ icon: String, tint: Color?) -> some View {
        let warn = tint != nil
        let accent: Color = warn ? .orange : Theme.cyan
        let caption: String = car ? "Fahrt" : (free ? "Freemodus" : (phase == .run ? "Fertig um \(end.formatted(date: .omitted, time: .shortened))" : "Dauer \(minutes) Min"))
        return VStack(spacing: 22) {
            HStack(spacing: 8) {
                Circle().fill(accent).frame(width: 8, height: 8).opacity(pulse ? 1 : 0.3)
                Text(phase == .wait ? "BEREIT" : (warn ? "ACHTUNG" : "VERSCHLOSSEN")).font(.caption.weight(.bold)).tracking(3)
            }
            .padding(.horizontal, 14).padding(.vertical, 7).background(Capsule().fill(Color.white.opacity(0.08)))
            ZStack {
                dial(progress: progress, accent: accent)
                VStack(spacing: 4) {
                    Image(systemName: icon).font(.title3).foregroundColor(accent).scaleEffect(pulse ? 1.12 : 0.95)
                    Text(time).font(.system(size: 62, weight: .semibold, design: .rounded).monospacedDigit())
                        .minimumScaleFactor(0.6).lineLimit(1)
                    Text(caption).font(.footnote.weight(.medium)).foregroundColor(Color.white.opacity(0.55))
                }
                .frame(width: 210)
            }
            .frame(width: 300, height: 300)
            Text(text)
                .multilineTextAlignment(.center).lineLimit(3).fixedSize(horizontal: false, vertical: true)
                .foregroundColor(tint ?? Color.gray).padding(.horizontal)
            if phase == .run {
                Label("ca. +\(previewXP) XP", systemImage: "bolt.fill").font(.footnote.weight(.semibold)).foregroundColor(Theme.cyan)
                    .padding(.horizontal, 12).padding(.vertical, 6).background(Capsule().fill(Color.white.opacity(0.07)))
            }
            GhostButton(title: free && phase == .run ? (car ? "Fahrt beenden" : "Sitzung beenden") : "Abbrechen", icon: "xmark", sound: .tap) { cancelTapped() }
                .padding(.horizontal, 60)
        }
    }

    private var okView: some View {
        VStack(spacing: 14) {
            if reward.extended {
                FlameView(size: 96)
                Text("\(reward.streakDays) Tage Serie").font(.system(size: 34, weight: .heavy, design: .rounded)).foregroundColor(.orange)
            } else {
                Image(systemName: "checkmark.seal.fill").font(.system(size: 80)).foregroundStyle(Theme.glow).scaleEffect(pulse ? 1.2 : 0.8)
            }
            Text(car ? "Fahrt beendet" : (free ? "Freemodus beendet" : "Geschafft!")).font(.largeTitle.bold())
            Text("\(doneMinutes) Minuten Fokus").foregroundColor(.gray)
            Card {
                VStack(spacing: 8) {
                    xpRow(free ? "Freemodus (reduziert)" : "Sitzung", reward.base)
                    if reward.goal > 0 { xpRow("Tagesziel erreicht", reward.goal) }
                    if reward.streak > 0 { xpRow("Serien-Bonus", reward.streak) }
                    Divider().background(Color.white.opacity(0.2))
                    HStack { Text("Gesamt").bold(); Spacer(); Text("+\(reward.total) XP").font(.title3.bold()).foregroundColor(Theme.cyan) }
                }
            }
            .padding(.horizontal, 30)
            if !newOrbs.isEmpty {
                PrimaryButton(title: "Tresor öffnen (\(newOrbs.count))", icon: "lock.open.fill", sound: .open) { showOpen = true }
                    .padding(.horizontal, 50).padding(.top, 6)
                GhostButton(title: "Später", icon: "clock", sound: .tap) { dismiss() }.padding(.horizontal, 50)
            } else {
                PrimaryButton(title: "Fertig", icon: "checkmark") { dismiss() }
                    .padding(.horizontal, 50)
                    .padding(.top, 6)
            }
        }
    }

    private func xpRow(_ t: String, _ v: Int) -> some View {
        HStack { Text(t).foregroundColor(.gray); Spacer(); Text("+\(v) XP").bold() }
    }

    private var failView: some View {
        VStack(spacing: 20) {
            Image(systemName: "xmark.octagon.fill").font(.system(size: 80)).foregroundColor(.orange).scaleEffect(pulse ? 1.1 : 0.9)
            Text("Abgebrochen").font(.title.bold())
            Text(free ? "Im Freemodus zählen erst volle Minuten." : "Das Handy hat den Tresor verlassen.").foregroundColor(.gray)
            PrimaryButton(title: "Schließen", icon: "xmark") { dismiss() }
                .padding(.horizontal, 50)
                .padding(.top, 10)
        }
    }

    // MARK: Logik

    private func go(_ p: Phase) {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.82)) { phase = p }
    }

    private func cancelTapped() {
        if phase == .run { if free { finishFree() } else { askCancel = true } } else { dismiss() }
    }

    // Eintauchen startet automatisch, sobald das Handy (Kamera) in den platzierten Tresor gelegt wird
    private func tryDive() {
        guard phase == .place, placed, info.placed, !diving, computeInPlace() else { return }
        startDive()
    }

    // Eintauchen: Kamera zoomt in den platzierten Tresor, Tunnel, Blitz, dann Sitzung
    private func startDive() {
        diveAnchor = info.screenAnchor
        withAnimation(.easeIn(duration: 1.0)) { diving = true }
        for (i, d) in [0.0, 0.3, 0.55, 0.75, 0.9].enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + d) { Feedback.impact(i < 3 ? .medium : .heavy) }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.95) { withAnimation(.easeIn(duration: 0.18)) { flash = 1 } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.15) {
            Sound.shared.play(.lock)
            startWait()
            withAnimation(.easeOut(duration: 0.6)) { flash = 0 }
        }
    }

    private func startCar() {
        startedAt = Date(); end = startedAt; left = 0; upSince = nil
        phase = .run; inPlace = true
        UIApplication.shared.isIdleTimerDisabled = true
        Live.start(tag: "Fahrt", start: startedAt, end: nil)
    }

    private func startWait() {
        go(.wait)
        UIApplication.shared.isIdleTimerDisabled = true
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        mm.deviceMotionUpdateInterval = 0.2
        mm.startDeviceMotionUpdates(to: .main) { m, _ in z = m?.gravity.z ?? 0 }
    }

    // Mit AR: dauerhaft prüfen, ob das Handy am Tresor liegt (Display oben/unten egal).
    // Fällt das Tracking aus (Kamera verdeckt): war im Tresor und liegt weiter flach.
    private func computeInPlace() -> Bool {
        if car { return true }
        let flat = abs(z) > 0.8
        if !info.placed { return flat }
        return info.tracking ? info.inside : (info.lastInside && flat)
    }

    private func step() {
        inPlace = computeInPlace()
        if phase == .place { tryDive() }
        if phase == .wait, inPlace {
            startedAt = Date()
            end = Date().addingTimeInterval(Double(minutes) * 60)
            left = free ? 0 : minutes * 60
            upSince = nil
            liftLeft = store.grace
            go(.run)
            Sound.shared.play(.lock)
            Live.start(tag: store.tag, start: startedAt, end: free ? nil : end)
            if store.hardMode && UserDefaults.standard.bool(forKey: "stOK") { Task { @MainActor in ScreenTime.shared.block() } }
            Feedback.impact(.heavy)
            if !free {
            let c = UNMutableNotificationContent()
            c.title = "Tresor geöffnet"
            c.body = "\(minutes) Minuten Fokus geschafft."
            c.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "end", content: c,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: Double(minutes * 60), repeats: false)))
            }
        } else if phase == .run {
            if free { left = Int(Date().timeIntervalSince(startedAt)) } else {
                left = max(0, Int(end.timeIntervalSinceNow.rounded(.up)))
                if left <= 0 { finish(true); return }
            }
            // Ohne harten Modus darfst du die App verlassen: nach der Rückkehr hast du 45 s, das Handy wieder in den Tresor zu legen
            if inPlace || Date().timeIntervalSince(lastActive) < (store.hardMode ? 6 : 45) {
                upSince = nil
                liftLeft = store.grace
            } else {
                if upSince == nil {
                    upSince = Date()
                    Sound.shared.play(.warn)
                    Feedback.notify(.warning)
                }
                let el = Date().timeIntervalSince(upSince ?? Date())
                liftLeft = max(0, store.grace - Int(el))
                if el > Double(store.grace) { if free { finishFree() } else { finish(false) } }
            }
        }
    }

    private func finishFree() { finish(left >= 60) }

    private func finish(_ ok: Bool) {
        Live.stop(); Task { @MainActor in ScreenTime.shared.unblock() }
        mm.stopDeviceMotionUpdates()
        UIApplication.shared.isIdleTimerDisabled = false
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["end"])
        if ok { doneMinutes = free ? max(1, left / 60) : minutes; reward = store.award(minutes: doneMinutes, free: free); store.checkMilestones(); newOrbs = store.unclaimed }
        Sound.shared.play(ok ? .success : .fail)
        Feedback.notify(ok ? .success : .error)
        go(ok ? .ok : .fail)
    }
}
