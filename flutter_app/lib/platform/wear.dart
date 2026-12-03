/// Phone to watch payload. Keys match [com.snapfast.app.wear.WearSync].
class WearPayload {
  const WearPayload({
    required this.activeStart,
    required this.targetH,
    required this.fastH,
    required this.eatStartMin,
    required this.protocol,
    required this.inWindow,
    required this.at,
    required this.streak,
    required this.kcal,
    required this.kcalTarget,
    required this.waterMl,
    required this.waterTarget,
    this.calm = false,
    this.line = '',
  });

  static const path = '/snapfast/fast';
  static const actionPath = '/snapfast/action';

  final int activeStart;
  final int targetH;
  final int fastH;
  final int eatStartMin;
  final String protocol;
  final bool inWindow;
  final int at;
  final int streak;
  final int kcal;
  final int kcalTarget;
  final int waterMl;
  final int waterTarget;
  final bool calm;
  final String line;

  Map<String, Object> toMap() => {
        'activeStart': activeStart,
        'targetH': targetH,
        'fastH': fastH,
        'eatStartMin': eatStartMin,
        'protocol': protocol,
        'inWindow': inWindow,
        'at': at,
        'streak': streak,
        'kcal': kcal,
        'kcalTarget': kcalTarget,
        'waterMl': waterMl,
        'waterTarget': waterTarget,
        'active': activeStart > 0,
        'calm': calm,
        'line': line,
      };
}

enum WearAction { start, end, water }

class WearActions {
  const WearActions._();

  static WearAction? parse(String raw) => switch (raw.trim()) {
        'start' => WearAction.start,
        'end' => WearAction.end,
        'water' => WearAction.water,
        _ => null,
      };
}

class WearStatus {
  const WearStatus({required this.paired, required this.nodes, this.note = ''});

  final bool paired;
  final int nodes;
  final String note;

  String get label => paired ? '$nodes watch${nodes == 1 ? '' : 'es'} paired' : 'No watch is paired.';
}

abstract class WearGateway {
  Future<WearStatus> status();
  Future<bool> push(WearPayload payload);
  void listen(void Function(String action) onAction);
}

class MemoryWearGateway implements WearGateway {
  WearStatus next = const WearStatus(paired: false, nodes: 0);
  WearPayload? last;
  void Function(String action)? handler;

  @override
  Future<WearStatus> status() async => next;

  @override
  Future<bool> push(WearPayload payload) async {
    last = payload;
    return next.paired;
  }

  @override
  void listen(void Function(String action) onAction) => handler = onAction;
}
