/// What the phone may send to the Apple Watch. Weight and meals stay off the watch.
class WatchSnapshot {
  const WatchSnapshot({required this.state, required this.gentle, required this.sinceMs});

  final String state;
  final bool gentle;
  final int sinceMs;

  static const keys = {'state', 'gentle', 'sinceMs'};

  factory WatchSnapshot.of({required bool fasting, required bool gentle, required int sinceMs}) {
    return WatchSnapshot(state: fasting ? 'fasting' : 'eating', gentle: gentle, sinceMs: fasting ? sinceMs : 0);
  }

  Map<String, Object> toMap() => {'state': state, 'gentle': gentle, 'sinceMs': sinceMs};

  String get face => state == 'fasting' ? 'Fasting' : 'Eating';

  bool get leaksPrivate => toMap().length != keys.length || toMap().keys.any((key) => !keys.contains(key));
}

class WatchCopy {
  const WatchCopy._();

  static const start = 'Start';
  static const end = 'End';
  static const title = 'SnapFast';
}
