import SwiftUI
import UIKit

enum Theme {
    static let cyan = Color(red: 0.80, green: 0.86, blue: 0.94)
    static let indigo = Color(red: 0.45, green: 0.40, blue: 1.0)
    static let violet = Color(red: 0.85, green: 0.40, blue: 1.0)
    static let bg = Color(red: 0.02, green: 0.02, blue: 0.05)
    static let glow = LinearGradient(colors: [Color(red: 0.95, green: 0.97, blue: 1.0), Color(red: 0.52, green: 0.60, blue: 0.72)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

enum Feedback {
    static var hapticOn: Bool { (UserDefaults.standard.object(forKey: "haptic") as? Bool) ?? true }
    static func impact(_ s: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard hapticOn else { return }
        UIImpactFeedbackGenerator(style: s).impactOccurred()
    }
    static func notify(_ t: UINotificationFeedbackGenerator.FeedbackType) {
        guard hapticOn else { return }
        UINotificationFeedbackGenerator().notificationOccurred(t)
    }
}

func fmt(_ m: Int) -> String { m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m)m" }

// MARK: - Hintergrund

struct BG: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15)) { tl in
            let x = CGFloat(sin(tl.date.timeIntervalSinceReferenceDate * 0.12)) * 0.5 + 0.5
            ZStack {
                Color(red: 0.03, green: 0.03, blue: 0.035)
                LinearGradient(stops: [
                    .init(color: .clear, location: max(0, x - 0.35)),
                    .init(color: Color.white.opacity(0.07), location: x),
                    .init(color: .clear, location: min(1, x + 0.35))
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color.white.opacity(0.06), .clear], center: UnitPoint(x: x, y: 0.08), startRadius: 0, endRadius: 380)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Karte

struct Card<C: View>: View {
    @ViewBuilder var c: C
    var body: some View {
        c.frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(LinearGradient(colors: [Color.white.opacity(0.08), Color.white.opacity(0.03)], startPoint: .top, endPoint: .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(LinearGradient(colors: [Color.white.opacity(0.24), Color.white.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1))
    }
}

// MARK: - Einblend-Animation (rein beim Erscheinen, raus beim Verlassen)

struct Appear: ViewModifier {
    let delay: Double
    @State private var shown = false
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 22)
            .scaleEffect(shown ? 1 : 0.96)
            .onAppear { withAnimation(.spring(response: 0.55, dampingFraction: 0.82).delay(delay)) { shown = true } }
            .onDisappear { shown = false }
    }
}

extension View {
    func appear(_ delay: Double = 0) -> some View { modifier(Appear(delay: delay)) }
}

// MARK: - Buttons (ganze Fläche tippbar)

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    var sound: SoundName = .tap
    let action: () -> Void
    var body: some View {
        Button {
            Sound.shared.play(sound)
            Feedback.impact(.heavy)
            action()
        } label: {
            HStack(spacing: 10) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.headline)
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Capsule().fill(Color.white))
            .shadow(color: Color.white.opacity(0.18), radius: 14, x: 0, y: 4)
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
    }
}

struct GhostButton: View {
    let title: String
    var icon: String? = nil
    var color: Color = .white
    var sound: SoundName = .tap
    let action: () -> Void
    var body: some View {
        Button {
            Sound.shared.play(sound)
            Feedback.impact(.light)
            action()
        } label: {
            HStack(spacing: 8) {
                if let icon = icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundColor(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Capsule().fill(Color.white.opacity(0.08)))
            .overlay(Capsule().stroke(Color.white.opacity(0.14)))
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
    }
}

struct Chip: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button {
            Sound.shared.play(.select)
            Feedback.impact(.light)
            action()
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(selected ? Color.black : Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(Capsule().fill(selected ? Color.white : Color.white.opacity(0.08)))
                .overlay(Capsule().stroke(Color.white.opacity(selected ? 0 : 0.12)))
                .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
    }
}

// MARK: - Fortschritt

struct GlowBar: View {
    let progress: Double
    @State private var shown = false
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1))
                Capsule().fill(Theme.glow)
                    .frame(width: g.size.width * CGFloat(shown ? min(1, max(0, progress)) : 0))
            }
        }
        .frame(height: 8)
        .animation(.easeOut(duration: 0.8), value: progress)
        .onAppear { withAnimation(.easeOut(duration: 0.9).delay(0.25)) { shown = true } }
        .onDisappear { shown = false }
    }
}

struct GlowRing: View {
    let progress: Double
    var lineWidth: CGFloat = 16
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.08), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(1, max(0, progress))))
                .stroke(Theme.glow, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: Theme.indigo.opacity(0.7), radius: 10)
        }
        .animation(.easeOut(duration: 0.8), value: progress)
    }
}

// MARK: - Konfetti

struct ConfettiPiece: Identifiable {
    let id = UUID()
    let x: CGFloat
    let size: CGFloat
    let delay: Double
    let hue: Double
}

struct Confetti: View {
    @State private var go = false
    @State private var pieces: [ConfettiPiece] = (0..<30).map { _ in
        ConfettiPiece(x: CGFloat.random(in: -170...170), size: CGFloat.random(in: 6...12),
                      delay: Double.random(in: 0...0.5), hue: Double.random(in: 0.45...0.9))
    }
    var body: some View {
        ZStack {
            ForEach(pieces) { p in
                Circle()
                    .fill(Color(hue: p.hue, saturation: 0.7, brightness: 1))
                    .frame(width: p.size, height: p.size)
                    .offset(x: p.x, y: go ? 420 : -380)
                    .opacity(go ? 0 : 1)
                    .animation(.easeIn(duration: 2.2).delay(p.delay), value: go)
            }
        }
        .allowsHitTesting(false)
        .onAppear { go = true }
    }
}

// MARK: - Tunnel (Eintauchen in den Tresor)

struct Tunnel: View {
    var speed: Double
    var strength: Double
    var body: some View {
        // GeometryReader + clipped: der Tunnel darf das Layout nie vergroessern
        GeometryReader { g in
            TimelineView(.animation) { tl in
                let t = tl.date.timeIntervalSinceReferenceDate * speed
                ZStack {
                    ForEach(0..<7, id: \.self) { i in
                        let p = (t + Double(i) / 7).truncatingRemainder(dividingBy: 1)
                        let q = CGFloat(p)
                        RoundedRectangle(cornerRadius: 30 + 90 * q, style: .continuous)
                            .stroke(Theme.cyan.opacity(p * (1 - p) * 4 * strength), lineWidth: 1 + 4 * q)
                            .frame(width: g.size.width * (0.15 + 1.2 * q * q), height: g.size.height * (0.1 + 1.1 * q * q))
                    }
                }
                .frame(width: g.size.width, height: g.size.height)
            }
        }
        .clipped()
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Serien-Flamme

struct FlameView: View {
    var size: CGFloat
    var active: Bool = true
    @State private var p = false
    var body: some View {
        Image(systemName: "flame.fill")
            .font(.system(size: size))
            .foregroundStyle(LinearGradient(colors: active ? [Color.yellow, Color.orange, Color.red] : [Color.gray, Color.gray.opacity(0.5)], startPoint: .top, endPoint: .bottom))
            .shadow(color: active ? Color.orange.opacity(p ? 0.9 : 0.35) : Color.clear, radius: p ? 22 : 8)
            .scaleEffect(p ? 1.08 : 0.96)
            .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { p = true } }
    }
}
