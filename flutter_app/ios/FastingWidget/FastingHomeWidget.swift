import SwiftUI
import WidgetKit

/// Home-screen and lock-screen widget. The clock is a system timer, so the
/// digits move without a refresh. Stage words change on a short timeline.
struct FastingEntry: TimelineEntry {
  let date: Date
  let state: SnapFastState
}

struct FastingProvider: TimelineProvider {
  func placeholder(in context: Context) -> FastingEntry {
    FastingEntry(date: Date(), state: .gallery)
  }

  func getSnapshot(in context: Context, completion: @escaping (FastingEntry) -> Void) {
    let stored = SnapFastState.read()
    let state = context.isPreview && stored.tone == .eating && !stored.running ? SnapFastState.gallery : stored
    completion(FastingEntry(date: Date(), state: state))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<FastingEntry>) -> Void) {
    let state = SnapFastState.read()
    let now = Date()
    var moments = [now]
    if state.running && state.tone == .fasting && state.end > state.start {
      for hours in SnapStage.boundaries(gentle: state.gentle, faith: state.faith, cap: state.cap) {
        let when = state.start.addingTimeInterval(hours * 3600)
        if when > now.addingTimeInterval(1) {
          moments.append(when)
        }
      }
      if state.end > now.addingTimeInterval(1) {
        moments.append(state.end)
      }
    }
    moments.sort()
    var seen = Set<Int>()
    let entries = moments.compactMap { moment -> FastingEntry? in
      let key = Int(moment.timeIntervalSince1970.rounded())
      guard seen.insert(key).inserted else { return nil }
      return FastingEntry(date: moment, state: state)
    }
    let reload: Date
    if let last = moments.last, last > now {
      reload = last.addingTimeInterval(60)
    } else if state.running {
      reload = now.addingTimeInterval(30 * 60)
    } else {
      reload = now.addingTimeInterval(6 * 3600)
    }
    completion(Timeline(entries: entries, policy: .after(reload)))
  }
}

struct FastingHomeWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "FastingHomeWidget", provider: FastingProvider()) { entry in
      FastingFace(entry: entry)
    }
    .configurationDisplayName("SnapFast")
    .description("The fast, at a glance.")
    .supportedFamilies([
      .systemSmall,
      .systemMedium,
      .accessoryCircular,
      .accessoryRectangular,
      .accessoryInline,
    ])
  }
}

struct FastingFace: View {
  var entry: FastingEntry

  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var scheme

  private var accessory: Bool {
    switch family {
    case .accessoryCircular, .accessoryRectangular, .accessoryInline:
      return true
    default:
      return false
    }
  }

  var body: some View {
    let copy = entry.state.display(at: entry.date)
    let chrome = SnapChrome(dark: scheme == .dark, tone: copy.tone)
    face(copy: copy, chrome: chrome)
      .snapWidgetBackground(chrome: chrome, accessory: accessory)
  }

  @ViewBuilder
  private func face(copy: SnapCopy, chrome: SnapChrome) -> some View {
    switch family {
    case .systemMedium:
      FastingMedium(state: entry.state, copy: copy, chrome: chrome)
    case .accessoryRectangular:
      FastingRectangular(state: entry.state, copy: copy, chrome: chrome, accessory: true)
    case .accessoryCircular:
      FastingCircular(state: entry.state, copy: copy, chrome: chrome)
    case .accessoryInline:
      FastingInline(state: entry.state, copy: copy, chrome: chrome)
    default:
      FastingSmall(state: entry.state, copy: copy, chrome: chrome)
    }
  }
}

/// System font on iOS is SF Pro. Gentle and Faith never mount the timer.
struct SnapTimerText: View {
  var state: SnapFastState
  var countsDown: Bool
  var color: Color
  var font: Font

  var body: some View {
    if let range = state.timerRange(countsDown: countsDown) {
      Text(timerInterval: range, countsDown: countsDown)
        .font(font)
        .monospacedDigit()
        .foregroundStyle(color)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }
  }
}

struct SnapRing: View {
  var state: SnapFastState
  var countsDown: Bool
  var color: Color
  var track: Color
  var width: CGFloat

  var body: some View {
    TimelineView(.periodic(from: state.start, by: 30)) { context in
      let progress = ringProgress(at: context.date)
      ZStack {
        Circle().stroke(track, style: StrokeStyle(lineWidth: width))
        Circle()
          .trim(from: 0, to: progress)
          .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round))
          .rotationEffect(.degrees(-90))
      }
    }
    .accessibilityHidden(true)
  }

  private func ringProgress(at date: Date) -> Double {
    if !countsDown { return 1 }
    let span = state.end.timeIntervalSince(state.start)
    guard span > 0 else { return 0 }
    return min(max(date.timeIntervalSince(state.start) / span, 0), 1)
  }
}

struct SnapMark: View {
  var state: SnapFastState
  var copy: SnapCopy
  var chrome: SnapChrome
  var size: CGFloat

  var body: some View {
    ZStack {
      if copy.showsTimer {
        SnapRing(
          state: state,
          countsDown: copy.countsDown,
          color: chrome.accent,
          track: chrome.track,
          width: max(3, size / 14)
        )
      } else {
        Circle().stroke(chrome.accent, lineWidth: max(3, size / 14))
      }
      if size >= 40 {
        Text(SnapStage.mark(copy.headline))
          .font(.system(size: size * 0.2, weight: .semibold))
          .foregroundStyle(chrome.text)
          .lineLimit(1)
          .minimumScaleFactor(0.5)
      }
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }
}

struct FastingSmall: View {
  var state: SnapFastState
  var copy: SnapCopy
  var chrome: SnapChrome

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text("SnapFast")
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(chrome.label)
        .tracking(1.1)
      Spacer(minLength: 0)
      Text(copy.headline)
        .font(.system(.headline, weight: .semibold))
        .foregroundStyle(chrome.text)
        .lineLimit(2)
        .minimumScaleFactor(0.65)
      if copy.showsTimer {
        SnapTimerText(
          state: state,
          countsDown: copy.countsDown,
          color: chrome.accent,
          font: .system(.title3, design: .rounded)
        )
      }
      Text(copy.line)
        .font(.system(.caption))
        .foregroundStyle(chrome.label)
        .lineLimit(2)
    }
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
  }
}

struct FastingMedium: View {
  var state: SnapFastState
  var copy: SnapCopy
  var chrome: SnapChrome

  var body: some View {
    HStack(alignment: .center, spacing: 14) {
      SnapMark(state: state, copy: copy, chrome: chrome, size: 76)
      VStack(alignment: .leading, spacing: 4) {
        Text("SnapFast")
          .font(.system(size: 12, weight: .semibold))
          .foregroundStyle(chrome.label)
          .tracking(1.1)
        Text(copy.headline)
          .font(.system(.title3, weight: .semibold))
          .foregroundStyle(chrome.text)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
        if copy.showsTimer {
          SnapTimerText(
            state: state,
            countsDown: copy.countsDown,
            color: chrome.accent,
            font: .system(.title2, design: .rounded)
          )
        }
        Text(copy.line)
          .font(.system(.caption))
          .foregroundStyle(chrome.label)
          .lineLimit(2)
      }
      Spacer(minLength: 0)
    }
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
  }
}

struct FastingRectangular: View {
  var state: SnapFastState
  var copy: SnapCopy
  var chrome: SnapChrome
  var accessory: Bool

  var body: some View {
    HStack(spacing: 8) {
      SnapMark(state: state, copy: copy, chrome: chrome, size: 36)
      VStack(alignment: .leading, spacing: 1) {
        Text(copy.headline)
          .font(.system(.headline, weight: .semibold))
          .foregroundStyle(accessory ? Color.primary : chrome.text)
          .lineLimit(1)
          .minimumScaleFactor(0.7)
        if copy.showsTimer {
          SnapTimerText(
            state: state,
            countsDown: copy.countsDown,
            color: chrome.accent,
            font: .system(.caption, design: .rounded)
          )
        } else {
          Text(copy.line)
            .font(.system(.caption2))
            .foregroundStyle(accessory ? Color.secondary : chrome.label)
            .lineLimit(1)
        }
      }
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }
}

struct FastingCircular: View {
  var state: SnapFastState
  var copy: SnapCopy
  var chrome: SnapChrome

  var body: some View {
    SnapMark(state: state, copy: copy, chrome: chrome, size: 58)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(copy.headline)
  }
}

struct FastingInline: View {
  var state: SnapFastState
  var copy: SnapCopy
  var chrome: SnapChrome

  var body: some View {
    HStack(spacing: 4) {
      Text(SnapStage.mark(copy.headline))
        .lineLimit(1)
      if copy.showsTimer {
        SnapTimerText(
          state: state,
          countsDown: copy.countsDown,
          color: chrome.accent,
          font: .system(.body, design: .rounded)
        )
      }
    }
    .accessibilityElement(children: .combine)
  }
}

extension View {
  @ViewBuilder
  func snapWidgetBackground(chrome: SnapChrome, accessory: Bool) -> some View {
    if accessory {
      if #available(iOS 17.0, *) {
        containerBackground(for: .widget) { AccessoryWidgetBackground() }
      } else {
        background(AccessoryWidgetBackground())
      }
    } else if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { chrome.canvas }
    } else {
      background(chrome.canvas)
    }
  }
}

struct FastingHomeWidget_Previews: PreviewProvider {
  static var previews: some View {
    let now = Date()
    Group {
      FastingFace(entry: FastingEntry(date: now, state: .gallery))
        .previewContext(WidgetPreviewContext(family: .systemSmall))
        .previewDisplayName("Small dark")
      FastingFace(entry: FastingEntry(date: now, state: .gallery))
        .environment(\.colorScheme, .light)
        .previewContext(WidgetPreviewContext(family: .systemMedium))
        .previewDisplayName("Medium light")
      FastingFace(entry: FastingEntry(date: now, state: .gentleGallery))
        .previewContext(WidgetPreviewContext(family: .systemSmall))
        .previewDisplayName("Gentle")
      FastingFace(entry: FastingEntry(date: now, state: .faithGallery))
        .previewContext(WidgetPreviewContext(family: .accessoryRectangular))
        .previewDisplayName("Faith lock")
      FastingFace(entry: FastingEntry(date: now, state: .missedGallery))
        .previewContext(WidgetPreviewContext(family: .systemSmall))
        .previewDisplayName("Missed")
      FastingFace(entry: FastingEntry(date: now, state: .lockedGallery))
        .environment(\.colorScheme, .light)
        .previewContext(WidgetPreviewContext(family: .systemMedium))
        .previewDisplayName("Paused")
    }
  }
}
