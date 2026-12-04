import AVFoundation
import Flutter
import Foundation
import Speech

#if canImport(ActivityKit)
import ActivityKit
#endif
#if canImport(Speech)
import Speech
#endif

/// Starts the Live Activity from copy the Dart side already made Gentle and Faith safe.
class LiveFastBridge {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.snapfast.app/live", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "update", let args = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      let title = args["title"] as? String ?? "Fasting"
      let body = args["body"] as? String ?? ""
      let progress = args["progress"] as? Int ?? 0
      let defaults = UserDefaults(suiteName: "group.com.snapfast.app") ?? UserDefaults.standard
      defaults.set(title, forKey: "title")
      defaults.set(body, forKey: "detail")
      defaults.set(progress, forKey: "progress")
      #if canImport(ActivityKit)
      if #available(iOS 16.2, *) {
        FastingActivityHandle.update(title: title, body: body, progress: progress)
      }
      #endif
      result(nil)
    }
  }
}

#if canImport(ActivityKit)
@available(iOS 16.2, *)
struct FastingActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    var title: String
    var body: String
    var progress: Int
  }
}

@available(iOS 16.2, *)
enum FastingActivityHandle {
  static func update(title: String, body: String, progress: Int) {
    let state = FastingActivityAttributes.ContentState(title: title, body: body, progress: progress)
    let content = ActivityContent(state: state, staleDate: nil)
    if title == "Eating window" {
      for activity in Activity<FastingActivityAttributes>.activities {
        Task { await activity.end(content, dismissalPolicy: .immediate) }
      }
      return
    }
    if let current = Activity<FastingActivityAttributes>.activities.first {
      Task { await current.update(content) }
      return
    }
    _ = try? Activity.request(attributes: FastingActivityAttributes(), content: content, pushType: nil)
  }
}
#endif

/// On-device speech. A missing recognizer reports false so the field stays typed.
class SpeechBridge: NSObject, SFSpeechRecognizerDelegate {
  private let channel: FlutterMethodChannel
  private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en_US"))
  private var request: SFSpeechAudioBufferRecognitionRequest?
  private var task: SFSpeechRecognitionTask?
  private let audio = AVAudioEngine()
  private var listening = false

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.snapfast.app/speech", binaryMessenger: messenger)
    let bridge = SpeechBridge(channel: channel)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "listen":
        bridge.listen(result: result)
      case "stop":
        bridge.stop()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    objc_setAssociatedObject(channel, &speechKey, bridge, .OBJC_ASSOCIATION_RETAIN)
  }

  init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  func listen(result: @escaping FlutterResult) {
    #if canImport(Speech)
    SFSpeechRecognizer.requestAuthorization { status in
      DispatchQueue.main.async {
        guard status == .authorized, let recognizer = self.recognizer, recognizer.isAvailable else {
          result(false)
          return
        }
        self.start(recognizer: recognizer)
        result(true)
      }
    }
    #else
    result(false)
    #endif
  }

  private func start(recognizer: SFSpeechRecognizer) {
    stop()
    listening = true
    let next = SFSpeechAudioBufferRecognitionRequest()
    request = next
    let input = audio.inputNode
    let format = input.outputFormat(forBus: 0)
    input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
      next.append(buffer)
    }
    audio.prepare()
    try? audio.start()
    task = recognizer.recognitionTask(with: next) { [weak self] speech, _ in
      guard let words = speech?.bestTranscription.formattedString, !words.isEmpty else { return }
      self?.channel.invokeMethod("onWords", arguments: words)
    }
  }

  func stop() {
    guard listening else { return }
    listening = false
    audio.stop()
    audio.inputNode.removeTap(onBus: 0)
    request?.endAudio()
    task?.cancel()
    request = nil
    task = nil
  }
}

private var speechKey: UInt8 = 0
