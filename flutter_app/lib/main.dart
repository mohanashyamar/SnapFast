import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'boot.dart';
import 'data/db.dart';
import 'data/settings.dart';
import 'debug_log.dart';
import 'platform/health_share_store.dart';
import 'state/providers.dart';
import 'widgets/log_gate.dart';
import 'widgets/snap_guard.dart';

void main() {
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    SnapGuard.installReleaseHooks();
    final clock = Stopwatch()..start();
    final prefs = await SharedPreferences.getInstance();
    final store = PrefsSettingsStore(prefs);
    final settings = store.load();
    AppBoot.boundImageCache();
    BootClock.criticalMicros = clock.elapsedMicroseconds;
    // The database and Firebase start now and finish after the first frame.
    final opening = SnapFastDb.open();
    runApp(ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(settings),
        settingsStoreProvider.overrideWithValue(store),
      ],
      child: LogGate(
        opening: opening,
        onFrame: () => unawaited(AppBoot.deferred(settings)),
        ready: (db) => ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
            healthShareStoreProvider.overrideWithValue(PrefsHealthShareStore(prefs)),
          ],
          child: const SnapFastApp(),
        ),
      ),
    ));
  }, (error, stack) {
    debugNote('zone', error);
  });
}
