import 'reminders.dart';

abstract class NotificationGateway {
  Future<bool> requestPermission();
  Future<void> replace(List<PlannedNotice> items);
  Future<void> showNow(PlannedNotice notice);
}

class MemoryNotificationGateway implements NotificationGateway {
  bool allowed = true;
  List<PlannedNotice> scheduled = const [];
  PlannedNotice? shown;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Future<void> replace(List<PlannedNotice> items) async => scheduled = items;

  @override
  Future<void> showNow(PlannedNotice notice) async => shown = notice;
}
