import 'reminders.dart';

abstract class NotificationGateway {
  Future<bool> requestPermission();
  Future<void> replace(List<PlannedNotice> items);
  Future<void> showNow(PlannedNotice notice);
  Future<void> showOngoing({required String title, required String body, required int progress, required bool showProgress});
  Future<void> clearOngoing();
}

class MemoryNotificationGateway implements NotificationGateway {
  bool allowed = true;
  List<PlannedNotice> scheduled = const [];
  PlannedNotice? shown;
  ({String title, String body, int progress})? ongoing;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> replace(List<PlannedNotice> items) async => scheduled = items;

  @override
  Future<void> showNow(PlannedNotice notice) async => shown = notice;

  @override
  Future<void> showOngoing({required String title, required String body, required int progress, required bool showProgress}) async {
    ongoing = (title: title, body: body, progress: showProgress ? progress : 0);
  }

  @override
  Future<void> clearOngoing() async => ongoing = null;
}
