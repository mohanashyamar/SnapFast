import SwiftUI
import WidgetKit

/// Home-screen widget. Reads the same title and detail the Android widget uses.
/// This file belongs in a Widget Extension target, which is not in the Xcode project yet.
struct FastingEntry: TimelineEntry {
  let date: Date
  let title: String
  let detail: String
}

struct FastingProvider: TimelineProvider {
  func placeholder(in context: Context) -> FastingEntry {
    FastingEntry(date: Date(), title: "Fasting", detail: "The fast is underway.")
  }

  func getSnapshot(in context: Context, completion: @escaping (FastingEntry) -> Void) {
    completion(read())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<FastingEntry>) -> Void) {
    completion(Timeline(entries: [read()], policy: .after(Date().addingTimeInterval(15 * 60))))
  }

  private func read() -> FastingEntry {
    let defaults = UserDefaults(suiteName: "group.com.snapfast.app")
    return FastingEntry(
      date: Date(),
      title: defaults?.string(forKey: "title") ?? "SnapFast",
      detail: defaults?.string(forKey: "detail") ?? ""
    )
  }
}

struct FastingHomeWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "FastingHomeWidget", provider: FastingProvider()) { entry in
      VStack(alignment: .leading, spacing: 4) {
        Text(entry.title)
        Text(entry.detail)
      }
      .padding()
    }
    .configurationDisplayName("SnapFast")
    .description("The fast, at a glance.")
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
  }
}
