import SwiftUI
import CoreMotion

struct SplitMix: RandomNumberGenerator {
    var s: UInt64
    mutating func next() -> UInt64 {
        s &+= 0x9E3779B97F4A7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

func fnv1a(_ s: String) -> UInt64 {
    var h: UInt64 = 14695981039346656037
    for b in s.utf8 { h ^= UInt64(b); h = h &* 1099511628211 }
    return h
}

func orbColor(_ h: Double, _ s: Double, _ b: Double, _ a: Double = 1) -> Color {
    Color(hue: h.truncatingRemainder(dividingBy: 1), saturation: min(1, max(0, s)), brightness: min(1, max(0, b)), opacity: a)
}

/// Jeder Orb wird deterministisch aus seiner Meilenstein-ID erzeugt: Farben, Muster, Schweif, Bubbleness
struct OrbSpec {
    var hues: [Double]
    var sat: Double
    var bri: Double
    var pattern: Int      // 0 glatt, 1 Streifen, 2 Punkte, 3 Ringe, 4 Spirale, 5 Wellen, 6 Funken, 7 Blasen, 8 Marmor
    var patScale: Double
    var patAngle: Double
    var trail: Int        // 0 keiner, 1 Komet, 2 Funken, 3 Band, 4 Echo-Ringe
    var trailLen: Double
    var bubble: Double
    var speed: Double
    var glow: Double
    var rarity: Int

    init(seed: String, rarity: Int) {
        var g = SplitMix(s: fnv1a(seed))
        func r(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &g) }
        let base = r(0, 1)
        let spread = r(0.08, 0.5)
        let n = 2 + min(2, rarity / 2 + Int(r(0, 1.6)))
        var hs: [Double] = []
        for i in 0..<n {
            let sign: Double = r(0, 1) < 0.5 ? 1.0 : -1.0
            hs.append((base + spread * Double(i) * sign + 2).truncatingRemainder(dividingBy: 1))
        }
        hues = hs
        sat = r(0.55, 0.95)
        bri = r(0.8, 1.0)
        pattern = Int(r(0, 8.999))
        patScale = r(0.6, 1.6)
        patAngle = r(0, 6.28)
        trail = (rarity == 0 && r(0, 1) < 0.4) ? 0 : Int(r(1, 4.99))
        trailLen = r(0.7, 1.6) + Double(rarity) * 0.15
        bubble = r(0.05, 0.2)
        speed = r(0.6, 1.5)
        glow = 0.25 + Double(rarity) * 0.12 + r(0, 0.1)
        self.rarity = rarity
    }
}

func rarityColor(_ r: Int) -> Color {
    [Color.gray, Color.cyan, Color.purple, Color.orange, Color.pink][min(4, max(0, r))]
}

/// Kipp-Sensor: Orbs schwappen, wenn du das Handy neigst
final class Tilt {
    static let shared = Tilt()
    private let mm = CMMotionManager()
    private var users = 0
    var gx = 0.0, gy = 0.0
    func start() {
        users += 1
        if users == 1 {
            mm.deviceMotionUpdateInterval = 1.0 / 30
            mm.startDeviceMotionUpdates(to: .main) { [weak self] m, _ in
                if let g = m?.gravity { self?.gx = g.x; self?.gy = -g.y }
            }
        }
    }
    func stop() {
        users = max(0, users - 1)
        if users == 0 { mm.stopDeviceMotionUpdates(); gx = 0; gy = 0 }
    }
}

/// Weicher Koerper: Federring mit Druck, Wellen laufen um den Rand, Schwerpunkt federt
final class Jelly {
    static let n = 48
    var r = [Double](repeating: 0, count: Jelly.n)
    var v = [Double](repeating: 0, count: Jelly.n)
    var cx = 0.0, cy = 0.0, vx = 0.0, vy = 0.0
    var press = 0.0
    var last = 0.0

    func kick(_ a: Double, _ f: Double) {
        for i in 0..<Jelly.n {
            let ang = Double(i) / Double(Jelly.n) * 2 * Double.pi
            v[i] -= f * pow(max(0, cos(ang - a)), 2)
        }
    }

    func step(t: Double, down: Bool, angle: Double, follow: CGPoint?, gx: Double, gy: Double, bubble: Double, speed: Double) {
        var dt = last == 0 ? 1.0 / 60 : t - last
        last = t
        dt = min(max(dt, 0), 1.0 / 20)
        let sub = 3, h = dt / Double(sub), n = Jelly.n
        press += ((down ? 1.0 : 0.0) - press) * min(1, dt * 16)
        for _ in 0..<sub {
            var mean = 0.0
            for x in r { mean += x }
            mean /= Double(n)
            var acc = [Double](repeating: 0, count: n)
            for i in 0..<n {
                let a = Double(i) / Double(n) * 2 * Double.pi
                let l = r[(i + n - 1) % n], rt = r[(i + 1) % n]
                var f = -70 * r[i] + 420 * (l + rt - 2 * r[i]) - 3.4 * v[i] - 140 * mean
                f -= 15 * press * pow(max(0, cos(a - angle)), 2)
                f += 16 * (gx * cos(a) + gy * sin(a))
                f += bubble * 55 * (0.55 * sin(3 * a + t * 1.3 * speed) + 0.32 * sin(5 * a - t * 1.7 * speed + 1) + 0.25 * sin(2 * a + t * 0.9 * speed + 2))
                acc[i] = f
            }
            for i in 0..<n { v[i] += acc[i] * h; r[i] += v[i] * h }
            let tx = Double(follow?.x ?? 0) * 0.35 + gx * 0.10
            let ty = Double(follow?.y ?? 0) * 0.35 + gy * 0.10
            vx += (-30 * (cx - tx) - 4.5 * vx) * h
            vy += (-30 * (cy - ty) - 4.5 * vy) * h
            cx += vx * h; cy += vy * h
        }
    }
}

/// Wabbelnder, blubbernder Orb. Beruehren und druecken laesst ihn schwabbeln.
struct OrbView: View {
    let spec: OrbSpec
    var interactive = false
    @State private var touchAt = Date.distantPast
    @State private var down = false
    @State private var ang = 0.0
    @State private var jelly = Jelly()
    @State private var follow: CGPoint?

    var body: some View {
        GeometryReader { g in
            TimelineView(.animation) { tl in
                Canvas { ctx, size in draw(ctx, size, tl.date) }
            }
            .contentShape(Rectangle())
            .gesture(drag(g.size), including: interactive ? .all : .none)
        }
        .onAppear { if interactive { Tilt.shared.start() } }
        .onDisappear { if interactive { Tilt.shared.stop() } }
    }

    private func drag(_ size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { v in
                let dx = Double(v.location.x - size.width / 2), dy = Double(v.location.y - size.height / 2)
                let R = Double(min(size.width, size.height)) * 0.3
                ang = atan2(dy, dx)
                follow = CGPoint(x: max(-1, min(1, dx / R)), y: max(-1, min(1, dy / R)))
                if !down { down = true; jelly.kick(ang, 1.4); Feedback.impact(.soft) }
            }
            .onEnded { _ in
                down = false; follow = nil
                jelly.kick(ang, -2.6)
                Feedback.impact(.light)
            }
    }

    private func star(_ c: CGPoint, _ r: CGFloat) -> Path {
        var p = Path()
        for i in 0..<8 {
            let a = Double(i) / 8 * 2 * Double.pi - Double.pi / 2
            let rr = i % 2 == 0 ? r : r * 0.3
            let pt = CGPoint(x: c.x + CGFloat(cos(a)) * rr, y: c.y + CGFloat(sin(a)) * rr)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private func circle(_ c: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
    }

    private func blobPath(_ ctr: CGPoint, _ R: CGFloat) -> Path {
        let n = Jelly.n
        var pts: [CGPoint] = []
        for i in 0..<n {
            let a = Double(i) / Double(n) * 2 * Double.pi
            let rr = CGFloat(1 + jelly.r[i]) * R
            pts.append(CGPoint(x: ctr.x + CGFloat(cos(a)) * rr, y: ctr.y + CGFloat(sin(a)) * rr))
        }
        func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        var p = Path()
        p.move(to: mid(pts[n - 1], pts[0]))
        for i in 0..<n { p.addQuadCurve(to: mid(pts[i], pts[(i + 1) % n]), control: pts[i]) }
        p.closeSubpath()
        return p
    }

    private func blob(_ ctr: CGPoint, _ R: CGFloat, _ t: Double, _ d: Double) -> Path {
        var p = Path()
        let n = 72
        for i in 0...n {
            let a = Double(i) / Double(n) * 2 * Double.pi
            var rr = 1.0 + spec.bubble * (0.55 * sin(3 * a + t * 1.3 * spec.speed) + 0.32 * sin(5 * a - t * 1.7 * spec.speed + 1) + 0.25 * sin(2 * a + t * 0.9 * spec.speed + 2))
            let k = cos(a - ang)
            rr -= d * pow(max(0, k), 1.4)
            rr += d * 0.45 * pow(max(0, -k), 1.4)
            let pt = CGPoint(x: ctr.x + CGFloat(cos(a) * rr) * R, y: ctr.y + CGFloat(sin(a) * rr) * R)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private func draw(_ c: GraphicsContext, _ size: CGSize, _ date: Date) {
        var ctx = c
        let t = date.timeIntervalSinceReferenceDate
        let w = size.width, h = size.height, m = min(w, h)
        let R = m * (spec.trail == 0 ? 0.32 : 0.27)
        let amp: CGFloat = spec.trail == 0 ? 0.035 : 0.13
        func pos(_ tt: Double) -> CGPoint {
            CGPoint(x: w / 2 + CGFloat(cos(tt * 0.8 * spec.speed)) * m * amp, y: h / 2 + CGFloat(sin(tt * 1.1 * spec.speed)) * m * amp * 0.8)
        }
        jelly.step(t: t, down: down, angle: ang, follow: follow,
                   gx: interactive ? Tilt.shared.gx : 0, gy: interactive ? Tilt.shared.gy : 0,
                   bubble: spec.bubble, speed: spec.speed)
        let base0 = pos(t)
        let c0 = CGPoint(x: base0.x + CGFloat(jelly.cx) * R * 0.6, y: base0.y + CGFloat(jelly.cy) * R * 0.6)
        let hc = spec.hues
        let c1 = orbColor(hc[0], spec.sat, spec.bri)
        let c2 = orbColor(hc[1], spec.sat, spec.bri)
        let c3 = orbColor(hc[hc.count > 2 ? 2 : 1], spec.sat * 0.8, 1)

        // Schweif
        switch spec.trail {
        case 1:
            for k in stride(from: 14, through: 1, by: -1) {
                let p = pos(t - Double(k) * 0.06 * spec.trailLen)
                let f = 1 - Double(k) / 15
                ctx.fill(circle(p, R * CGFloat(f)), with: .color(c2.opacity(0.28 * f)))
            }
        case 2:
            for k in 0..<20 {
                let sd = Double(k)
                let age = (t * 0.7 + sd * 0.37).truncatingRemainder(dividingBy: 1.3)
                let p = pos(t - age * 0.25 * spec.trailLen)
                let o = CGPoint(x: p.x + CGFloat(sin(sd * 12.9) * age) * R * 0.9, y: p.y + CGFloat(cos(sd * 7.7) * age) * R * 0.9)
                ctx.fill(star(o, R * 0.1 * CGFloat(1.3 - age)), with: .color((k % 2 == 0 ? c3 : Color.white).opacity(1 - age / 1.3)))
            }
        case 3:
            for k in 0..<28 {
                let p0 = pos(t - Double(k) * 0.035 * spec.trailLen)
                let p1 = pos(t - Double(k + 1) * 0.035 * spec.trailLen)
                var seg = Path(); seg.move(to: p0); seg.addLine(to: p1)
                let f = 1 - Double(k) / 28
                ctx.stroke(seg, with: .color(c2.opacity(0.5 * f)), style: StrokeStyle(lineWidth: R * 1.4 * CGFloat(f), lineCap: .round))
            }
        case 4:
            for k in 0..<3 {
                let ph = (t * 0.5 * spec.speed + Double(k) / 3).truncatingRemainder(dividingBy: 1)
                ctx.stroke(circle(c0, R * CGFloat(1.1 + ph * 0.9)), with: .color(c2.opacity((1 - ph) * 0.5)), lineWidth: 2)
            }
        default: break
        }

        let path = blobPath(c0, R)
        ctx.drawLayer { l in
            l.addFilter(.shadow(color: c1.opacity(spec.glow + 0.2), radius: R * 0.45, x: 0, y: 0))
            l.fill(path, with: .color(c1.opacity(0.9)))
        }
        let hl = CGPoint(x: c0.x - R * 0.35, y: c0.y - R * 0.4)
        ctx.fill(path, with: .radialGradient(Gradient(stops: [
            .init(color: orbColor(hc[0], spec.sat * 0.35, 1), location: 0),
            .init(color: c1, location: 0.35),
            .init(color: c2.opacity(0.95), location: 0.85),
            .init(color: orbColor(hc[1], spec.sat, spec.bri * 0.45), location: 1)
        ]), center: hl, startRadius: 0, endRadius: R * 1.7))

        // Muster
        ctx.drawLayer { l in
            l.clip(to: path)
            switch spec.pattern {
            case 1:
                l.translateBy(x: c0.x, y: c0.y)
                l.rotate(by: .radians(spec.patAngle + t * 0.15 * spec.speed))
                let gap = R * 0.34 * CGFloat(spec.patScale)
                for i in -9...9 { l.fill(Path(CGRect(x: CGFloat(i) * gap, y: -R * 2, width: gap * 0.38, height: R * 4)), with: .color(c3.opacity(0.32))) }
            case 2:
                let gap = R * 0.3 * CGFloat(spec.patScale)
                for i in -6...6 { for j in -6...6 {
                    let ph = sin(t * 1.5 * spec.speed + Double(i * 3 + j * 5))
                    let r0 = gap * 0.22 * CGFloat(1 + 0.4 * ph)
                    let x = c0.x + CGFloat(i) * gap + (j % 2 == 0 ? 0 : gap / 2)
                    l.fill(circle(CGPoint(x: x, y: c0.y + CGFloat(j) * gap * 0.87), r0), with: .color(c3.opacity(0.4)))
                } }
            case 3:
                for k in 0..<7 {
                    let ph = (Double(k) / 7 + t * 0.18 * spec.speed).truncatingRemainder(dividingBy: 1)
                    l.stroke(circle(c0, R * 1.5 * CGFloat(ph)), with: .color(c3.opacity(0.45 * (1 - ph))), lineWidth: R * 0.06)
                }
            case 4:
                for arm in 0..<3 {
                    var p = Path()
                    for s in 0...60 {
                        let th = Double(s) / 60 * 5 + t * 0.6 * spec.speed + Double(arm) * 2.094
                        let rr = R * 1.4 * CGFloat(Double(s) / 60)
                        let pt = CGPoint(x: c0.x + CGFloat(cos(th)) * rr, y: c0.y + CGFloat(sin(th)) * rr)
                        if s == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                    }
                    l.stroke(p, with: .color(c3.opacity(0.45)), lineWidth: R * 0.12)
                }
            case 5:
                for j in -7...7 {
                    var p = Path()
                    for s in 0...30 {
                        let x = c0.x - R * 1.3 + CGFloat(s) / 30 * R * 2.6
                        let y = c0.y + CGFloat(j) * R * 0.22 * CGFloat(spec.patScale) + CGFloat(sin(Double(s) * 0.5 + t * 1.2 * spec.speed + Double(j))) * R * 0.07
                        if s == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
                    }
                    l.stroke(p, with: .color(c3.opacity(0.35)), lineWidth: R * 0.07)
                }
            case 6:
                for k in 0..<14 {
                    let a = Double(k) * 2.399
                    let rr = R * CGFloat(0.15 + 0.8 * Double((k * 37) % 100) / 100)
                    let tw = 0.5 + 0.5 * sin(t * 2.2 * spec.speed + Double(k) * 1.7)
                    let pt = CGPoint(x: c0.x + CGFloat(cos(a)) * rr, y: c0.y + CGFloat(sin(a)) * rr)
                    l.fill(star(pt, R * 0.1 * CGFloat(0.5 + tw)), with: .color(Color.white.opacity(0.35 + 0.5 * tw)))
                }
            case 7:
                for k in 0..<9 {
                    let ph = (t * 0.12 * spec.speed + Double(k) * 0.113).truncatingRemainder(dividingBy: 1)
                    let pt = CGPoint(x: c0.x + CGFloat(sin(Double(k) * 2.1)) * R * 0.7, y: c0.y + R * (1.1 - 2.2 * CGFloat(ph)))
                    let rr = R * CGFloat(0.1 + 0.03 * Double((k * 7) % 5))
                    l.fill(circle(pt, rr), with: .color(Color.white.opacity(0.08)))
                    l.stroke(circle(pt, rr), with: .color(Color.white.opacity(0.45)), lineWidth: 1.5)
                }
            case 8:
                l.addFilter(.blur(radius: R * 0.12))
                for k in 0..<4 {
                    let a = t * 0.2 * spec.speed + Double(k) * 1.6
                    let pt = CGPoint(x: c0.x + CGFloat(cos(a)) * R * 0.5, y: c0.y + CGFloat(sin(a * 1.3)) * R * 0.5)
                    l.fill(circle(pt, R * 0.55), with: .color(orbColor(hc[k % hc.count], 0.9, 1, 0.5)))
                }
            default: break
            }
        }

        // Irisierende Schicht, leuchtender Kern, Fresnel-Rand, Kaustik
        ctx.drawLayer { l in
            l.clip(to: path)
            l.opacity = 0.4
            l.blendMode = .screen
            let cols = hc.map { orbColor($0, 0.9, 1) } + [orbColor(hc[0] + 0.5, 0.8, 1), orbColor(hc[0], 0.9, 1)]
            l.fill(Path(CGRect(x: c0.x - R * 2, y: c0.y - R * 2, width: R * 4, height: R * 4)),
                   with: .conicGradient(Gradient(colors: cols), center: c0, angle: .radians(t * 0.35 * spec.speed)))
        }
        ctx.drawLayer { l in
            l.clip(to: path)
            l.addFilter(.blur(radius: R * 0.18))
            l.blendMode = .plusLighter
            let core = CGPoint(x: c0.x + CGFloat(sin(t * 0.8 * spec.speed)) * R * 0.15, y: c0.y + CGFloat(cos(t * 0.6 * spec.speed)) * R * 0.15)
            l.fill(circle(core, R * 0.45), with: .color(c3.opacity(0.5)))
        }
        ctx.drawLayer { l in
            l.clip(to: path)
            l.addFilter(.blur(radius: R * 0.08))
            l.stroke(path, with: .color(Color.white.opacity(0.4)), lineWidth: R * 0.28)
        }
        ctx.drawLayer { l in
            l.clip(to: path)
            l.addFilter(.blur(radius: R * 0.1))
            l.fill(Path(ellipseIn: CGRect(x: c0.x - R * 0.5, y: c0.y + R * 0.5, width: R * 1.0, height: R * 0.3)), with: .color(c3.opacity(0.5)))
        }

        // Schatten unten, Glanz oben, Rand
        ctx.fill(path, with: .linearGradient(Gradient(colors: [Color.clear, Color.black.opacity(0.35)]),
                                             startPoint: CGPoint(x: c0.x, y: c0.y), endPoint: CGPoint(x: c0.x, y: c0.y + R * 1.2)))
        ctx.drawLayer { l in
            l.clip(to: path)
            l.addFilter(.blur(radius: R * 0.06))
            l.fill(Path(ellipseIn: CGRect(x: c0.x - R * 0.62, y: c0.y - R * 0.72, width: R * 0.7, height: R * 0.38)), with: .color(Color.white.opacity(0.75)))
            l.fill(Path(ellipseIn: CGRect(x: c0.x + R * 0.25, y: c0.y + R * 0.45, width: R * 0.4, height: R * 0.22)), with: .color(c3.opacity(0.55)))
        }
        ctx.stroke(path, with: .color(Color.white.opacity(0.35)), lineWidth: max(1, R * 0.025))

        // Seltene Orbs bekommen kreisende Funken
        if spec.rarity >= 3 {
            for k in 0..<6 {
                let a = t * 0.9 * spec.speed + Double(k) * 1.047
                let pt = CGPoint(x: c0.x + CGFloat(cos(a)) * R * 1.35, y: c0.y + CGFloat(sin(a)) * R * 1.35)
                let tw = 0.5 + 0.5 * sin(t * 3 + Double(k))
                ctx.fill(star(pt, R * 0.1 * CGFloat(0.6 + tw * 0.6)), with: .color(Color.white.opacity(0.5 + 0.4 * tw)))
            }
        }
    }
}
