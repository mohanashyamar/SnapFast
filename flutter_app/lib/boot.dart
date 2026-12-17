import 'dart:io';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'config.dart';
import 'data/settings.dart';
import 'debug_log.dart';
import 'domain/fast_clock.dart';
import 'domain/meal_jpeg.dart';
import 'platform/crash_report.dart';

/// Times recorded around [main]. Tests and a profile run can read them.
class BootClock {
  const BootClock._();

  static int criticalMicros = 0;
  static int deferredMicros = 0;
}

/// Work that can wait until the first frame is on screen.
class AppBoot {
  const AppBoot._();

  /// False until Firebase finishes, or immediately when this build has no Firebase project.
  static bool firebaseReady = false;

  /// Work that must not block the first frame. The database opens through [LogGate].
  static const backgroundSteps = ['database', 'firebase', 'app-check', 'monotonic-clock', 'crash-reports'];

  static const deferredSteps = ['monotonic-clock', 'image-cache', 'firebase', 'app-check', 'crash-reports'];

  /// Signed-in account UI waits until Firebase is up. A build with no project stays signed out.
  static bool accountReady({required bool configured, required bool firebaseReady}) => !configured || firebaseReady;

  /// A debug App Check provider is only for a debug run or the staging flavor.
  static bool useDebugProvider({required bool requested, required bool debugMode, required bool staging}) =>
      requested && (debugMode || staging);

  static void boundImageCache() {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = PhotoBudget.images;
    cache.maximumSizeBytes = PhotoBudget.bytes;
  }

  static Future<void> deferred(Settings settings) async {
    final clock = Stopwatch()..start();
    await bindMonotonic();
    boundImageCache();
    if (!AppConfig.firebaseConfigured) {
      firebaseReady = true;
    } else {
      try {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: AppConfig.apiKey,
            appId: AppConfig.appId,
            messagingSenderId: AppConfig.senderId,
            projectId: AppConfig.projectId,
          ),
        );
        firebaseReady = true;
      } catch (error) {
        firebaseReady = false;
        debugNote('firebase', error);
      }
      if (firebaseReady) {
        try {
          final debugProvider = useDebugProvider(
            requested: AppConfig.appCheckDebug,
            debugMode: kDebugMode,
            staging: AppConfig.staging,
          );
          await FirebaseAppCheck.instance.activate(
            providerAndroid: debugProvider ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
            providerApple: debugProvider ? const AppleDebugProvider() : const AppleAppAttestProvider(),
          );
        } catch (error) {
          debugNote('app-check', error);
        }
      }
    }
    if (settings.crashReports) {
      try {
        await CrashReport.start();
      } catch (error) {
        debugNote('crash', error);
      }
    }
    BootClock.deferredMicros = clock.elapsedMicroseconds;
  }

  /// One sample of time-since-boot. Failures leave the UTC timestamp in charge.
  static Future<void> bindMonotonic() async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') return;
    try {
      const channel = MethodChannel('com.snapfast.app/platform');
      final value = await channel.invokeMethod<int>('elapsedRealtime');
      if (value != null) FastClock.bindSample(value);
    } catch (error) {
      debugNote('clock', error);
    }
  }
}
