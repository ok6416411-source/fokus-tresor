import WidgetKit
import SwiftUI
import ActivityKit

@main
struct FocusWidgets: WidgetBundle {
    var body: some Widget { FocusLive() }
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
