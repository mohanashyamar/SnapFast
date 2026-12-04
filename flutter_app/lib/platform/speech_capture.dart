import 'package:flutter/services.dart';

import '../debug_log.dart';

/// On-device speech. A missing recognizer stays quiet and returns false.
class SpeechCapture {
  const SpeechCapture._();

  static const _channel = MethodChannel('com.snapfast.app/speech');

  static Future<bool> listen(void Function(String words) onWords) async {
    try {
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onWords') onWords('${call.arguments ?? ''}');
      });
      return await _channel.invokeMethod<bool>('listen') ?? false;
    } catch (error) {
      debugNote('speech', error);
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (error) {
      debugNote('speech stop', error);
    }
  }
}
