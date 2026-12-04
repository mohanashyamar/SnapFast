import 'package:home_widget/home_widget.dart';

import '../debug_log.dart';

/// Pushes the fasting line to the Android home widget. Failures stay quiet.
class HomeBridge {
  const HomeBridge._();

  static Future<void> push(String title, String detail) async {
    try {
      await HomeWidget.saveWidgetData<String>('title', title);
      await HomeWidget.saveWidgetData<String>('detail', detail);
      await HomeWidget.updateWidget(qualifiedAndroidName: 'com.snapfast.app.FastingWidget');
    } catch (error) {
      debugNote('home widget', error);
    }
  }
}
