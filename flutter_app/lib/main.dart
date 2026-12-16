import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'boot.dart';
import 'data/db.dart';
import 'data/settings.dart';
import 'debug_log.dart';
import 'state/providers.dart';
import 'widgets/snap_guard.dart';

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    SnapGuard.installReleaseHooks();
    final clock = Stopwatch()..start();
    final prefs = await SharedPreferences.getInstance();
    final store = PrefsSettingsStore(prefs);
    final settings = store.load();
    final db = await SnapFastDb.open();
    AppBoot.boundImageCache();
    BootClock.criticalMicros = clock.elapsedMicroseconds;
    runApp(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(settings),
        settingsStoreProvider.overrideWithValue(store),
        dbProvider.overrideWithValue(db),
      ],
      child: const SnapFastApp(),
    ));
    // Firebase, the monotonic clock, and crash reporting wait for the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(AppBoot.deferred(settings));
    });
  }, (error, stack) {
    debugNote('zone', error);
  });
}
