import 'dart:async';

import 'package:snapfast/domain/pebbles.dart';
import 'package:snapfast/platform/haptics.dart';

Future<void> testExecutable(Future<void> Function() testMain) async {
  HapticsService.debugReduceMotion = true;
  PebbleSession.reset();
  await testMain();
}
