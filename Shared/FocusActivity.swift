import ActivityKit
import Foundation

struct FocusAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var start: Date
        var end: Date?      // nil = Freemodus (zaehlt hoch)
    }
    var tag: String
}
