import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'config.dart';
import 'data/db.dart';
import 'data/settings.dart';
import 'platform/crash_report.dart';
import 'platform/health_share_store.dart';
import 'state/providers.dart';
import 'widgets/snap_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SnapGuard.install();
  final prefs = await SharedPreferences.getInstance();
  final store = PrefsSettingsStore(prefs);
  final settings = store.load();
  final db = await SnapFastDb.open();
  if (AppConfig.firebaseConfigured) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: AppConfig.apiKey,
        appId: AppConfig.appId,
        messagingSenderId: AppConfig.senderId,
        projectId: AppConfig.projectId,
      ),
    );
    await FirebaseAppCheck.instance.activate(
      providerAndroid: AppConfig.appCheckDebug ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
      providerApple: AppConfig.appCheckDebug ? const AppleDebugProvider() : const AppleAppAttestProvider(),
    );
  }
  if (settings.crashReports) await CrashReport.start();
  runApp(ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(store),
      healthShareStoreProvider.overrideWithValue(PrefsHealthShareStore(prefs)),
      dbProvider.overrideWithValue(db),
    ],
    child: const SnapFastApp(),
  ));
}
