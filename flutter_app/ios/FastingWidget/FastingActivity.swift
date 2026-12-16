import ActivityKit
import SwiftUI
import WidgetKit

/// Lock screen and Dynamic Island for a manual fast. The activity ends when
/// the fast ends. The ring and the stage name follow the same words as the widget.
@available(iOS 16.2, *)
struct FastingLiveWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: FastingActivityAttributes.self) { context in
      FastingLockScreen(state: context.state.asState)
    } dynamicIsland: { context in
      FastingIsland(state: context.state.asState)
    }
  }
}

@available(iOS 16.2, *)
struct FastingLockScreen: View {
  var state: SnapFastState

  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let copy = state.display(at: Date())
    let chrome = SnapChrome(dark: scheme == .dark, tone: .fasting)
    HStack(spacing: 12) {
      SnapMark(state: state, copy: copy, chrome: chrome, size: 52)
      VStack(alignment: .leading, spacing: 2) {
        Text(copy.headline)
          .font(.system(.headline, weight: .semibold))
          .foregroundStyle(chrome.text)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
        if copy.showsTimer {
          SnapTimerText(
            state: state,
            countsDown: copy.countsDown,
            color: chrome.accent,
            font: .system(.title3, design: .rounded)
          )
        }
        Text(copy.showsTimer ? "Names mark the clock." : copy.line)
          .font(.system(.caption))
          .foregroundStyle(chrome.label)
          .lineLimit(2)
      }
      Spacer(minLength: 0)
    }
    .padding(16)
    .activityBackgroundTint(chrome.card)
    .accessibilityElement(children: .combine)
  }
}

@available(iOS 16.2, *)
struct FastingIsland: View {
  var state: SnapFastState

  var body: some View {
    let copy = state.display(at: Date())
    let chrome = SnapChrome(dark: true, tone: .fasting)
    DynamicIsland {
      DynamicIslandExpandedRegion(.leading) {
        SnapMark(state: state, copy: copy, chrome: chrome, size: 44)
      }
      DynamicIslandExpandedRegion(.center) {
        Text(copy.headline)
          .font(.system(.headline, weight: .semibold))
          .foregroundStyle(chrome.text)
          .lineLimit(2)
          .minimumScaleFactor(0.7)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      DynamicIslandExpandedRegion(.trailing) {
        if copy.showsTimer {
          SnapTimerText(
            state: state,
            countsDown: copy.countsDown,
            color: chrome.accent,
            font: .system(.title3, design: .rounded)
          )
        } else {
          Text(SnapStage.mark(copy.headline))
            .font(.system(.caption, weight: .semibold))
            .foregroundStyle(chrome.accent)
        }
      }
      DynamicIslandExpandedRegion(.bottom) {
        Text(copy.showsTimer ? "Names mark the clock." : copy.line)
          .font(.system(.caption2))
          .foregroundStyle(chrome.label)
          .frame(maxWidth: .infinity, alignment: .leading)
          .lineLimit(1)
      }
    } compactLeading: {
      SnapMark(state: state, copy: copy, chrome: chrome, size: 22)
    } compactTrailing: {
      if copy.showsTimer {
        SnapTimerText(
          state: state,
          countsDown: copy.countsDown,
          color: chrome.accent,
          font: .system(.caption2, design: .rounded)
        )
      } else {
        Text(SnapStage.mark(copy.headline))
          .font(.system(.caption2, weight: .semibold))
          .foregroundStyle(chrome.text)
          .lineLimit(1)
      }
    } minimal: {
      SnapMark(state: state, copy: copy, chrome: chrome, size: 16)
    }
    .keylineTint(chrome.accent)
  }
}

@available(iOS 16.2, *)
struct FastingActivity_Previews: PreviewProvider {
  static var previews: some View {
    Group {
      FastingLockScreen(state: .gallery)
        .previewDisplayName("Lock dark")
      FastingLockScreen(state: .gallery)
        .environment(\.colorScheme, .light)
        .previewDisplayName("Lock light")
      FastingLockScreen(state: .gentleGallery)
        .previewDisplayName("Gentle")
      FastingLockScreen(state: .faithGallery)
        .previewDisplayName("Faith")
    }
    .previewLayout(.sizeThatFits)
  }
}
