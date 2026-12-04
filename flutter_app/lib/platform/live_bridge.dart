import 'package:flutter/services.dart';

import '../debug_log.dart';

/// iOS Live Activity and Dynamic Island. Android uses the ongoing notification.
class LiveBridge {
  const LiveBridge._();

  static const _channel = MethodChannel('com.snapfast.app/live');

  static Future<void> push(String title, String body, int progress) async {
    try {
      await _channel.invokeMethod<void>('update', {
        'title': title,
        'body': body,
        'progress': progress,
      });
    } catch (error) {
      debugNote('live activity', error);
    }
  }
}
