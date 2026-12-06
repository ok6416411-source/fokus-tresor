import WidgetKit
import SwiftUI
import ActivityKit

@main
struct FocusWidgets: WidgetBundle {
    var body: some Widget {
        FocusLive()
        FocusProgressWidget()
    }
}

struct FocusClock: View {
    let state: FocusAttributes.ContentState
    var body: some View {
        if let e = state.end {
            Text(timerInterval: state.start...e, countsDown: true)
        } else {
            Text(state.start, style: .timer)
        }
    }
}

struct FocusLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusAttributes.self) { ctx in
            HStack(spacing: 14) {
                Image(systemName: "lock.fill").font(.title).foregroundColor(.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tresor verschlossen").font(.headline)
                    Text(ctx.attributes.tag).font(.caption).foregroundColor(.gray)
                }
                Spacer()
                FocusClock(state: ctx.state)
                    .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                    .multilineTextAlignment(.trailing)
            }
            .padding()
            .activityBackgroundTint(Color.black)
            .activitySystemActionForegroundColor(Color.white)
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Image(systemName: "lock.fill").foregroundColor(.cyan) }
                DynamicIslandExpandedRegion(.trailing) {
                    FocusClock(state: ctx.state).font(.title2.monospacedDigit()).multilineTextAlignment(.trailing)
                }
                DynamicIslandExpandedRegion(.bottom) { Text("Tresor verschlossen: \(ctx.attributes.tag)") }
            } compactLeading: {
                Image(systemName: "lock.fill").foregroundColor(.cyan)
            } compactTrailing: {
                FocusClock(state: ctx.state).monospacedDigit().frame(width: 54)
            } minimal: {
                Image(systemName: "lock.fill").foregroundColor(.cyan)
            }
        }
    }
}

// MARK: - Home-Screen- und Sperrbildschirm-Widgets

struct SnapEntry: TimelineEntry {
    let date: Date
    let snap: SharedData.Snapshot
}

struct SnapProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapEntry {
        SnapEntry(date: Date(), snap: SharedData.Snapshot(streak: 7, today: 45, goal: 120, xp: 640, level: 4, week: [10, 30, 0, 45, 60, 20, 45], doneToday: true))
    }
    func getSnapshot(in context: Context, completion: @escaping (SnapEntry) -> Void) {
        completion(SnapEntry(date: Date(), snap: SharedData.read()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapEntry>) -> Void) {
        completion(Timeline(entries: [SnapEntry(date: Date(), snap: SharedData.read())], policy: .after(Date().addingTimeInterval(1800))))
    }
}

extension View {
    @ViewBuilder func widgetBG() -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(for: .widget) { Color(red: 0.04, green: 0.04, blue: 0.045) }
        } else {
            self.background(Color(red: 0.04, green: 0.04, blue: 0.045))
        }
    }
}

struct SnapView: View {
    let e: SnapEntry
    @Environment(\.widgetFamily) private var family
    private var frac: Double { min(1, Double(e.snap.today) / Double(max(1, e.snap.goal))) }
    private let silver = Color(red: 0.8, green: 0.86, blue: 0.94)

    var body: some View {
        switch family {
        case .accessoryCircular:
            Gauge(value: frac) { Image(systemName: "flame.fill") } currentValueLabel: { Text("\(e.snap.streak)") }
                .gaugeStyle(.accessoryCircularCapacity)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label("Serie \(e.snap.streak) Tage", systemImage: "flame.fill").font(.headline)
                ProgressView(value: frac)
                Text("\(e.snap.today) von \(e.snap.goal) Min").font(.caption)
            }
        case .accessoryInline:
            Text("Serie \(e.snap.streak) | \(e.snap.today)/\(e.snap.goal) Min")
        case .systemMedium:
            HStack(spacing: 18) {
                ring.frame(width: 96, height: 96)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill").foregroundColor(.orange)
                        Text("\(e.snap.streak) Tage Serie").font(.headline).foregroundColor(.white)
                    }
                    Text("Level \(e.snap.level) | \(e.snap.xp) XP").font(.caption).foregroundColor(.gray)
                    HStack(alignment: .bottom, spacing: 5) {
                        let mx = max(1, e.snap.week.max() ?? 1)
                        ForEach(0..<7, id: \.self) { i in
                            RoundedRectangle(cornerRadius: 3).fill(silver.opacity(0.85))
                                .frame(width: 14, height: max(4, CGFloat(e.snap.week[i]) / CGFloat(mx) * 36))
                        }
                    }
                }
                Spacer()
            }
            .padding(6).widgetBG()
        default:
            VStack(spacing: 6) {
                ZStack {
                    ring
                    VStack(spacing: 0) {
                        Image(systemName: "flame.fill").foregroundColor(.orange).font(.caption)
                        Text("\(e.snap.streak)").font(.system(size: 30, weight: .heavy, design: .rounded)).foregroundColor(.white)
                    }
                }
                .frame(width: 92, height: 92)
                Text(e.snap.doneToday ? "Serie gesichert" : "Heute fokussieren").font(.caption2).foregroundColor(.gray)
            }
            .widgetBG()
        }
    }

    private var ring: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 9)
            Circle().trim(from: 0, to: frac).stroke(silver, style: StrokeStyle(lineWidth: 9, lineCap: .round)).rotationEffect(.degrees(-90))
            if family == .systemMedium {
                VStack(spacing: 0) {
                    Text("\(e.snap.today)").font(.system(size: 26, weight: .bold, design: .rounded)).foregroundColor(.white)
                    Text("Min").font(.caption2).foregroundColor(.gray)
                }
            }
        }
    }
}

struct FocusProgressWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FocusProgress", provider: SnapProvider()) { e in
            SnapView(e: e)
        }
        .configurationDisplayName("Fokus-Serie")
        .description("Deine Serie und der Fortschritt zum Tagesziel.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}
