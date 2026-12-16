import Foundation
import SwiftUI

#if canImport(ActivityKit)
import ActivityKit
#endif

/// Placeholder App Group. Register `group.com.snapfast.app` for the app id
/// `com.snapfast.app` and the widget id `com.snapfast.app.FastingWidget`,
/// then refresh both provisioning profiles. The same id lives in the
/// entitlements and in `iosSurfaceGroupId` on the Dart side.
enum SnapFastGroup {
  static let id = "group.com.snapfast.app"
}

enum SnapTone: String {
  case fasting
  case eating
  case missed
  case locked
}

/// Words and flags for one painted moment. The clock itself is a system timer.
struct SnapCopy {
  var headline: String
  var line: String
  var showsTimer: Bool
  var countsDown: Bool
  var tone: SnapTone
}

struct SnapFastState {
  var running: Bool
  var live: Bool
  var openEnded: Bool
  var start: Date
  var end: Date
  var gentle: Bool
  var faith: Bool
  var cap: Bool
  var tone: SnapTone
  var headline: String
  var line: String

  static let gallery = SnapFastState(
    running: true,
    live: true,
    openEnded: true,
    start: Date().addingTimeInterval(-12.5 * 3600),
    end: Date().addingTimeInterval(3.5 * 3600),
    gentle: false,
    faith: false,
    cap: false,
    tone: .fasting,
    headline: "Steady",
    line: "Time left"
  )

  static let gentleGallery = SnapFastState(
    running: true,
    live: true,
    openEnded: true,
    start: Date().addingTimeInterval(-6 * 3600),
    end: Date().addingTimeInterval(8 * 3600),
    gentle: true,
    faith: false,
    cap: true,
    tone: .fasting,
    headline: "Settling in",
    line: "The fast is underway."
  )

  static let faithGallery = SnapFastState(
    running: true,
    live: true,
    openEnded: true,
    start: Date().addingTimeInterval(-5 * 3600),
    end: Date().addingTimeInterval(11 * 3600),
    gentle: false,
    faith: true,
    cap: false,
    tone: .fasting,
    headline: "Fasting",
    line: "The fast is underway."
  )

  static let missedGallery = SnapFastState(
    running: false,
    live: false,
    openEnded: false,
    start: .distantPast,
    end: .distantPast,
    gentle: false,
    faith: false,
    cap: false,
    tone: .missed,
    headline: "A missed day",
    line: "A quiet miss."
  )

  static let lockedGallery = SnapFastState(
    running: false,
    live: false,
    openEnded: false,
    start: .distantPast,
    end: .distantPast,
    gentle: false,
    faith: false,
    cap: false,
    tone: .locked,
    headline: "Paused",
    line: "Resting today."
  )

  /// Keep these words aligned with `IosSurface` in `ios_surface.dart`.
  func display(at date: Date) -> SnapCopy {
    switch tone {
    case .missed:
      return SnapCopy(headline: "A missed day", line: "A quiet miss.", showsTimer: false, countsDown: false, tone: .missed)
    case .locked:
      let title = headline.isEmpty ? "Paused" : headline
      let detail = line.isEmpty ? "Resting today." : line
      return SnapCopy(headline: title, line: detail, showsTimer: false, countsDown: false, tone: .locked)
    case .eating:
      return SnapCopy(headline: "Eating window", line: "The window is open.", showsTimer: false, countsDown: false, tone: .eating)
    case .fasting:
      break
    }
    guard running, end > start else {
      return SnapCopy(headline: "Eating window", line: "The window is open.", showsTimer: false, countsDown: false, tone: .eating)
    }
    if !openEnded && date >= end {
      return SnapCopy(headline: "Eating window", line: "The window is open.", showsTimer: false, countsDown: false, tone: .eating)
    }
    let hours = date.timeIntervalSince(start) / 3600
    let stage = SnapStage.name(hours: hours, gentle: gentle, faith: faith, cap: cap)
    if faith {
      return SnapCopy(headline: "Fasting", line: "The fast is underway.", showsTimer: false, countsDown: false, tone: .fasting)
    }
    if gentle {
      return SnapCopy(headline: stage, line: "The fast is underway.", showsTimer: false, countsDown: false, tone: .fasting)
    }
    let past = date >= end
    return SnapCopy(
      headline: stage,
      line: past ? "Still going" : "Time left",
      showsTimer: true,
      countsDown: !past,
      tone: .fasting
    )
  }

  func timerRange(countsDown: Bool) -> ClosedRange<Date>? {
    let upper = countsDown ? end : start.addingTimeInterval(72 * 3600)
    guard upper > start else { return nil }
    return start...upper
  }

  static func read() -> SnapFastState {
    guard let defaults = UserDefaults(suiteName: SnapFastGroup.id) else { return .eatingQuiet }
    guard defaults.object(forKey: "snap_tone") != nil else { return .eatingQuiet }
    return SnapFastState(
      running: defaults.bool(forKey: "snap_running"),
      live: defaults.bool(forKey: "snap_live"),
      openEnded: defaults.bool(forKey: "snap_open_ended"),
      start: Date(timeIntervalSince1970: defaults.double(forKey: "snap_start")),
      end: Date(timeIntervalSince1970: defaults.double(forKey: "snap_end")),
      gentle: defaults.bool(forKey: "snap_gentle"),
      faith: defaults.bool(forKey: "snap_faith"),
      cap: defaults.bool(forKey: "snap_cap"),
      tone: SnapTone(rawValue: defaults.string(forKey: "snap_tone") ?? "") ?? .eating,
      headline: defaults.string(forKey: "snap_headline") ?? "Eating window",
      line: defaults.string(forKey: "snap_line") ?? ""
    )
  }

  static func decode(_ args: [String: Any]) -> SnapFastState {
    SnapFastState(
      running: snapBool(args, "running"),
      live: snapBool(args, "live"),
      openEnded: snapBool(args, "openEnded"),
      start: Date(timeIntervalSince1970: snapMillis(args, "startMs") / 1000),
      end: Date(timeIntervalSince1970: snapMillis(args, "endMs") / 1000),
      gentle: snapBool(args, "gentle"),
      faith: snapBool(args, "faith"),
      cap: snapBool(args, "cap"),
      tone: SnapTone(rawValue: args["tone"] as? String ?? "") ?? .eating,
      headline: args["headline"] as? String ?? "Eating window",
      line: args["line"] as? String ?? ""
    )
  }

  func write() {
    guard let defaults = UserDefaults(suiteName: SnapFastGroup.id) else { return }
    defaults.set(running, forKey: "snap_running")
    defaults.set(live, forKey: "snap_live")
    defaults.set(openEnded, forKey: "snap_open_ended")
    defaults.set(start.timeIntervalSince1970, forKey: "snap_start")
    defaults.set(end.timeIntervalSince1970, forKey: "snap_end")
    defaults.set(gentle, forKey: "snap_gentle")
    defaults.set(faith, forKey: "snap_faith")
    defaults.set(cap, forKey: "snap_cap")
    defaults.set(tone.rawValue, forKey: "snap_tone")
    defaults.set(headline, forKey: "snap_headline")
    defaults.set(line, forKey: "snap_line")
    _ = defaults.synchronize()
  }

  static let eatingQuiet = SnapFastState(
    running: false,
    live: false,
    openEnded: false,
    start: .distantPast,
    end: .distantPast,
    gentle: false,
    faith: false,
    cap: false,
    tone: .eating,
    headline: "Eating window",
    line: "The window is open."
  )
}

enum SnapStage {
  /// Same hour marks as `Stage.fromHours` in the Dart fasting engine.
  static func name(hours: Double, gentle: Bool, faith: Bool, cap: Bool) -> String {
    if faith { return "Fasting" }
    let raw = rawName(hours: hours)
    if (gentle || cap) && (raw == "Deep in your fast" || raw == "A long stretch") {
      return "Steady"
    }
    return raw
  }

  static func rawName(hours: Double) -> String {
    if hours >= 24 { return "A long stretch" }
    if hours >= 18 { return "Deep in your fast" }
    if hours >= 12 { return "Steady" }
    if hours >= 4 { return "Settling in" }
    return "Starting out"
  }

  static func boundaries(gentle: Bool, faith: Bool, cap: Bool) -> [Double] {
    if faith { return [] }
    if gentle || cap { return [4, 12] }
    return [4, 12, 18, 24]
  }

  static func mark(_ headline: String) -> String {
    switch headline {
    case "Starting out": return "Start"
    case "Settling in": return "Settling"
    case "Steady": return "Steady"
    case "Deep in your fast": return "Deep"
    case "A long stretch": return "Long"
    case "Fasting": return "Fast"
    case "Eating window": return "Eating"
    case "Paused": return "Pause"
    case "Fasting is off": return "Off"
    case "A missed day": return "Missed"
    default: return "Fast"
    }
  }
}

/// App palette. Missed and locked stay on slate `#6B7785` in both appearances.
struct SnapChrome {
  var dark: Bool
  var tone: SnapTone

  var slate: Color { Color(red: 107.0 / 255.0, green: 119.0 / 255.0, blue: 133.0 / 255.0) }
  var fasting: Color {
    dark
      ? Color(red: 31.0 / 255.0, green: 191.0 / 255.0, blue: 134.0 / 255.0)
      : Color(red: 14.0 / 255.0, green: 122.0 / 255.0, blue: 86.0 / 255.0)
  }
  var meal: Color {
    dark
      ? Color(red: 60.0 / 255.0, green: 180.0 / 255.0, blue: 232.0 / 255.0)
      : Color(red: 12.0 / 255.0, green: 110.0 / 255.0, blue: 147.0 / 255.0)
  }
  var canvas: Color {
    dark
      ? Color(red: 10.0 / 255.0, green: 13.0 / 255.0, blue: 16.0 / 255.0)
      : Color(red: 243.0 / 255.0, green: 245.0 / 255.0, blue: 247.0 / 255.0)
  }
  var card: Color {
    dark ? Color(red: 18.0 / 255.0, green: 22.0 / 255.0, blue: 28.0 / 255.0) : Color.white
  }
  var text: Color {
    dark
      ? Color(red: 242.0 / 255.0, green: 245.0 / 255.0, blue: 247.0 / 255.0)
      : Color(red: 18.0 / 255.0, green: 22.0 / 255.0, blue: 28.0 / 255.0)
  }
  var label: Color {
    dark
      ? Color(red: 139.0 / 255.0, green: 151.0 / 255.0, blue: 166.0 / 255.0)
      : Color(red: 92.0 / 255.0, green: 107.0 / 255.0, blue: 122.0 / 255.0)
  }
  var accent: Color {
    switch tone {
    case .fasting: return fasting
    case .eating: return meal
    case .missed, .locked: return slate
    }
  }
  var track: Color { accent.opacity(0.18) }
}

func snapBool(_ args: [String: Any], _ key: String) -> Bool {
  switch args[key] {
  case let value as Bool:
    return value
  case let value as NSNumber:
    return value.boolValue
  default:
    return false
  }
}

func snapMillis(_ args: [String: Any], _ key: String) -> Double {
  switch args[key] {
  case let value as NSNumber:
    return value.doubleValue
  case let value as Int:
    return Double(value)
  case let value as Double:
    return value
  default:
    return 0
  }
}

#if canImport(ActivityKit)
@available(iOS 16.2, *)
struct FastingActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var start: Date
    var end: Date
    var gentle: Bool
    var faith: Bool
    var cap: Bool
    var openEnded: Bool
    var headline: String
    var line: String

    var asState: SnapFastState {
      SnapFastState(
        running: true,
        live: true,
        openEnded: openEnded,
        start: start,
        end: end,
        gentle: gentle,
        faith: faith,
        cap: cap,
        tone: .fasting,
        headline: headline,
        line: line
      )
    }
  }
}
#endif
