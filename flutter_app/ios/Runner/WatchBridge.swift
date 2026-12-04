import Flutter
import WatchConnectivity

/// Phone side of the Apple Watch companion.
/// The watchOS app sources live in ios/SnapFastWatch and are not an Xcode target yet.
final class WatchBridge: NSObject, WCSessionDelegate {
  static let shared = WatchBridge()
  private var channel: FlutterMethodChannel?

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.snapfast.app/watch", binaryMessenger: messenger)
    shared.channel = channel
    channel.setMethodCallHandler { call, result in
      shared.push(call, result: result)
    }
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = shared
    WCSession.default.activate()
  }

  private func push(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "push", let args = call.arguments as? [String: Any] else {
      result(FlutterMethodNotImplemented)
      return
    }
    let payload: [String: Any] = [
      "state": args["state"] as? String ?? "eating",
      "gentle": args["gentle"] as? Bool ?? false,
      "sinceMs": args["sinceMs"] as? Int ?? 0,
    ]
    guard WCSession.isSupported(), WCSession.default.activationState == .activated else {
      result(nil)
      return
    }
    do {
      try WCSession.default.updateApplicationContext(payload)
    } catch {
      // The watch can be out of range. The phone fast still stands.
    }
    result(nil)
  }

  func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
    let command = message["command"] as? String ?? ""
    guard command == "start" || command == "end" else { return }
    channel?.invokeMethod("command", arguments: command)
  }

  func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}

  func sessionDidBecomeInactive(_ session: WCSession) {}

  func sessionDidDeactivate(_ session: WCSession) {
    WCSession.default.activate()
  }
}
