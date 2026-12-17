import Flutter
import Foundation
import WidgetKit

#if canImport(ActivityKit)
import ActivityKit
#endif

/// Receives the fast from Dart, stores it in the App Group, refreshes the
/// widget, and starts or ends the Live Activity.
enum IosSurfaceBridge {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.snapfast.app/ios_surface", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      if call.method == "excludeFromBackup" {
        guard let args = call.arguments as? [String: Any], let path = args["path"] as? String else {
          result(FlutterError(code: "path", message: "Missing path", details: nil))
          return
        }
        var url = URL(fileURLWithPath: path)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        result(nil)
        return
      }
      guard call.method == "sync", let args = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      let state = SnapFastState.decode(args)
      state.write()
      WidgetCenter.shared.reloadAllTimelines()
      if #available(iOS 16.2, *) {
        FastingActivityController.sync(state)
      }
      result(nil)
    }
  }
}

#if canImport(ActivityKit)
@available(iOS 16.2, *)
enum FastingActivityController {
  static func sync(_ state: SnapFastState) {
    let contentState = FastingActivityAttributes.ContentState(
      start: state.start,
      end: state.end,
      gentle: state.gentle,
      faith: state.faith,
      cap: state.cap,
      openEnded: state.openEnded,
      headline: state.headline,
      line: state.line
    )
    let content = ActivityContent(state: contentState, staleDate: staleDate(for: state))
    let activities = Activity<FastingActivityAttributes>.activities
    if !state.live {
      for activity in activities {
        Task { await activity.end(content, dismissalPolicy: .immediate) }
      }
      return
    }
    if let current = activities.first {
      Task { await current.update(content) }
      for extra in activities.dropFirst() {
        Task { await extra.end(content, dismissalPolicy: .immediate) }
      }
      return
    }
    do {
      _ = try Activity.request(attributes: FastingActivityAttributes(), content: content, pushType: nil)
    } catch {
      // Live Activities can be switched off. The fast still runs in the app.
    }
  }

  private static func staleDate(for state: SnapFastState) -> Date? {
    guard state.live, state.end > state.start else { return nil }
    let now = Date()
    var next = state.end
    for hours in SnapStage.boundaries(gentle: state.gentle, faith: state.faith, cap: state.cap) {
      let when = state.start.addingTimeInterval(hours * 3600)
      if when > now.addingTimeInterval(1) && when < next {
        next = when
      }
    }
    return next > now ? next : nil
  }
}
#endif
