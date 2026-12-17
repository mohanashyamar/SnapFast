import 'dart:io';

import 'package:home_widget/home_widget.dart';

import '../debug_log.dart';
import '../domain/widget_board.dart';

/// Pushes the fasting card to the Android home widgets. Failures stay quiet.
class HomeBridge {
  const HomeBridge._();

  static const smallWidget = 'com.snapfast.app.FastingWidget';
  static const mediumWidget = 'com.snapfast.app.FastingWidgetMedium';

  static Future<void> push(
    WidgetFace face, {
    int accentLight = 0,
    int inkLight = 0,
    int accentDark = 0,
    int inkDark = 0,
  }) async {
    try {
      if (Platform.isIOS) await HomeWidget.setAppGroupId('group.com.snapfast.app');
      await HomeWidget.saveWidgetData<int>('accentLight', accentLight);
      await HomeWidget.saveWidgetData<int>('inkLight', inkLight);
      await HomeWidget.saveWidgetData<int>('accentDark', accentDark);
      await HomeWidget.saveWidgetData<int>('inkDark', inkDark);
      await HomeWidget.saveWidgetData<String>('state', face.state);
      await HomeWidget.saveWidgetData<String>('stage', face.stage);
      await HomeWidget.saveWidgetData<String>('clock', face.clock);
      await HomeWidget.saveWidgetData<bool>('showClock', face.showClock);
      await HomeWidget.saveWidgetData<bool>('countDown', face.countDown);
      await HomeWidget.saveWidgetData<int>('anchorMs', face.anchorMs);
      await HomeWidget.saveWidgetData<String>('action', face.action);
      await HomeWidget.saveWidgetData<String>('actionLabel', face.actionLabel);
      await HomeWidget.saveWidgetData<String>('actionShort', face.actionShort);
      await HomeWidget.saveWidgetData<String>('tone', face.toneName);
      await HomeWidget.saveWidgetData<int>('refreshAtMs', face.refreshAtMs);
      await HomeWidget.saveWidgetData<String>('spoken', face.spoken);
      await HomeWidget.saveWidgetData<String>('title', face.state);
      await HomeWidget.saveWidgetData<String>('detail', face.showClock ? face.clock : face.stage);
      await HomeWidget.updateWidget(qualifiedAndroidName: smallWidget);
      await HomeWidget.updateWidget(qualifiedAndroidName: mediumWidget);
    } catch (error) {
      debugNote('home widget', error);
    }
  }
}
