import 'dart:io';

import 'package:flutter/services.dart';

import '../debug_log.dart';

class DeviceFacts {
  const DeviceFacts({this.sdkInt = 0, this.packageName = '', this.webClientId = ''});

  static const channel = MethodChannel('com.snapfast.app/platform');

  final int sdkInt;
  final String packageName;
  final String webClientId;

  static Future<DeviceFacts> load() async {
    if (Platform.environment['FLUTTER_TEST'] == 'true') return const DeviceFacts();
    try {
      final sdk = await channel.invokeMethod<int>('sdkInt') ?? 0;
      final pkg = await channel.invokeMethod<String>('packageName') ?? '';
      final web = await channel.invokeMethod<String>('webClientId') ?? '';
      return DeviceFacts(sdkInt: sdk, packageName: pkg, webClientId: web);
    } catch (error) {
      debugNote('device facts', error);
      return const DeviceFacts();
    }
  }
}
