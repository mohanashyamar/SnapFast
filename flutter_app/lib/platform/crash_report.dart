import 'package:sentry_flutter/sentry_flutter.dart';

import '../config.dart';

/// Drops identity from a crash event before it can leave the phone.
class CrashScrub {
  const CrashScrub._();

  static SentryEvent scrub(SentryEvent event) {
    final id = event.user?.id;
    event.user = id == null || id.isEmpty ? null : SentryUser(id: id);
    event.request = null;
    event.breadcrumbs = null;
    event.serverName = null;
    // ignore: deprecated_member_use
    event.extra = null;
    return event;
  }
}

/// Crash reporting. A build with no `SENTRY_DSN` does nothing, and reports stay off until opted in.
class CrashReport {
  const CrashReport._();

  static bool _started = false;

  static bool get configured => AppConfig.sentryDsn.isNotEmpty;

  static Future<void> start() async {
    if (!configured || _started) return;
    await SentryFlutter.init((options) {
      options.dsn = AppConfig.sentryDsn;
      options.sendDefaultPii = false;
      options.beforeSend = (event, hint) => CrashScrub.scrub(event);
    });
    _started = true;
  }

  static Future<void> stop() async {
    if (!configured || !_started) return;
    await Sentry.close();
    _started = false;
  }
}
