import 'package:flutter/foundation.dart';

/// Debug-only note. Logs the failure type, never the message, so tokens and
/// personal data stay out of the console.
void debugNote(String where, Object error) {
  if (kDebugMode) debugPrint('SnapFast $where: ${error.runtimeType}');
}

/// A route path only. Query strings are stripped by the caller.
void debugPath(String path) {
  if (kDebugMode) debugPrint('SnapFast route missing: $path');
}
