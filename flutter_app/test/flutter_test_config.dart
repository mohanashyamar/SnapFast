import 'dart:async';

import 'package:snapfast/platform/haptics.dart';

Future<void> testExecutable(Future<void> Function() testMain) async {
  HapticsService.debugReduceMotion = true;
  await testMain();
}
