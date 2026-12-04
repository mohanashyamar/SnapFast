import SwiftUI
import WatchConnectivity

/// A quiet face: Fasting or Eating, and Start or End. Gentle hides the clock.
struct FastFace: View {
  @StateObject private var link = WatchLink()

  var body: some View {
    VStack(spacing: 8) {
      Text(link.face)
        .font(.headline)
      if !link.gentle && link.fasting {
        Text(link.elapsed)
          .font(.caption2)
      }
      Button(link.fasting ? "End" : "Start") {
        link.send(link.fasting ? "end" : "start")
      }
      .buttonStyle(.borderedProminent)
    }
    .padding()
  }
}

final class WatchLink: NSObject, ObservableObject, WCSessionDelegate {
  @Published var face = "Eating"
  @Published var gentle = true
  @Published var fasting = false
  @Published var elapsed = ""

  override init() {
    super.init()
    guard WCSession.isSupported() else { return }
    WCSession.default.delegate = self
    WCSession.default.activate()
  }

  func send(_ command: String) {
    guard WCSession.isSupported(), WCSession.default.isReachable else { return }
    WCSession.default.sendMessage(["command": command], replyHandler: nil, errorHandler: nil)
  }

  func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
    apply(session.receivedApplicationContext)
  }

  func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
    apply(applicationContext)
  }

  private func apply(_ context: [String: Any]) {
    let state = context["state"] as? String ?? "eating"
    let quiet = context["gentle"] as? Bool ?? true
    let since = context["sinceMs"] as? Int ?? 0
    DispatchQueue.main.async {
      self.fasting = state == "fasting"
      self.gentle = quiet
      self.face = state == "fasting" ? "Fasting" : "Eating"
      if quiet || since <= 0 {
        self.elapsed = ""
      } else {
        let start = Date(timeIntervalSince1970: Double(since) / 1000)
        let minutes = max(0, Int(Date().timeIntervalSince(start) / 60))
        self.elapsed = "\(minutes / 60)h \(minutes % 60)m"
      }
    }
  }
}
