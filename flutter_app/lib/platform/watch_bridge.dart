import 'package:flutter/services.dart';

import '../debug_log.dart';
import '../domain/watch_link.dart';

/// Talks to the Apple Watch through WatchConnectivity. Missing on Android and in tests.
class WatchBridge {
  const WatchBridge._();

  static const channel = MethodChannel('com.snapfast.app/watch');

  static Future<void> push(WatchSnapshot snapshot) async {
    try {
      await channel.invokeMethod<void>('push', snapshot.toMap());
    } catch (error) {
      debugNote('watch', error);
    }
  }

  static void listen(void Function(String command)? onCommand) {
    channel.setMethodCallHandler((call) async {
      if (onCommand == null) return;
      if (call.method == 'command' && call.arguments is String) onCommand(call.arguments as String);
    });
  }
}
