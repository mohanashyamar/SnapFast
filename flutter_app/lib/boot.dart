import 'dart:io';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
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

  static const deferredSteps = ['monotonic-clock', 'image-cache', 'firebase', 'crash-reports'];

  static void boundImageCache() {
    final cache = PaintingBinding.instance.imageCache;
    cache.maximumSize = PhotoBudget.images;
    cache.maximumSizeBytes = PhotoBudget.bytes;
  }

  static Future<void> deferred(Settings settings) async {
    final clock = Stopwatch()..start();
    await bindMonotonic();
    boundImageCache();
    if (AppConfig.firebaseConfigured) {
      try {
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
      } catch (error) {
        debugNote('firebase', error);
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
