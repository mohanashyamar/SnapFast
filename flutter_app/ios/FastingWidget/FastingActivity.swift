import ActivityKit
import WidgetKit
import SwiftUI

/// Live Activity and Dynamic Island. The app writes the title and body.
/// This file belongs in a Widget Extension target, which is not in the Xcode project yet.
struct FastingActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var title: String
    var body: String
    var progress: Int
  }
}

struct FastingLiveWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: FastingActivityAttributes.self) { context in
      VStack(alignment: .leading, spacing: 4) {
        Text(context.state.title)
        Text(context.state.body)
        if context.state.progress > 0 {
          ProgressView(value: Double(context.state.progress), total: 100)
        }
      }
      .padding()
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.center) {
          Text(context.state.title)
          Text(context.state.body)
        }
      } compactLeading: {
        Text("Fast")
      } compactTrailing: {
        Text(context.state.title)
      } minimal: {
        Text("F")
      }
    }
  }
}
