import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';

/// Provides the current time. [ClockBuilder] is the only widget that rebuilds.
/// The clock on screen is minute resolution, so a production tick waits for
/// the next minute instead of waking the ring sixty times. Ancestors stay
/// still because the tick updates a notifier, not this element.
class LiveClock extends StatefulWidget {
  const LiveClock({super.key, required this.child, this.now, this.forceTick = false});

  final Widget child;
  final DateTime? now;

  /// Widget tests set `FLUTTER_TEST`, which freezes the clock. Tests that
  /// check isolation pass true here.
  final bool forceTick;

  static ValueNotifier<DateTime> listenableOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ClockScope>();
    assert(scope != null, 'LiveClock is missing above this widget');
    return scope!.now;
  }

  /// Delay until the next wall-clock minute. A tick inside the last moment
  /// waits a full minute so two frames do not land on the same minute.
  static Duration untilNextMinute(DateTime now) {
    final next = DateTime(now.year, now.month, now.day, now.hour, now.minute + 1);
    final delay = next.difference(now);
    if (delay < const Duration(milliseconds: 250)) return const Duration(minutes: 1);
    return delay;
  }

  /// Current time without subscribing. Safe inside button callbacks.
  static DateTime read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<_ClockScope>();
    return scope?.now.value ?? DateTime.now();
  }

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class ClockBuilder extends StatelessWidget {
  const ClockBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  Widget build(BuildContext context) {
    final clock = LiveClock.listenableOf(context);
    return ListenableBuilder(
      listenable: clock,
      builder: (context, _) => builder(context, clock.value),
    );
  }
}

class _LiveClockState extends State<LiveClock> {
  Timer? _timer;
  late final ValueNotifier<DateTime> _now;

  bool get _ticks => widget.now == null && (widget.forceTick || Platform.environment['FLUTTER_TEST'] != 'true');

  @override
  void initState() {
    super.initState();
    _now = ValueNotifier<DateTime>(widget.now ?? DateTime.now());
    _arm();
  }

  @override
  void didUpdateWidget(LiveClock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.now != null && widget.now != _now.value) {
      _now.value = widget.now!;
    }
    if (widget.forceTick != oldWidget.forceTick || (widget.now == null) != (oldWidget.now == null)) {
      _arm();
    }
  }

  void _arm() {
    _timer?.cancel();
    _timer = null;
    if (!_ticks) return;
    if (widget.forceTick) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _now.value = DateTime.now();
      });
      return;
    }
    _armMinute();
  }

  void _armMinute() {
    _timer = Timer(LiveClock.untilNextMinute(DateTime.now()), () {
      if (!mounted) return;
      _now.value = DateTime.now();
      _armMinute();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _now.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ClockScope(now: _now, child: widget.child);
}

class _ClockScope extends InheritedWidget {
  const _ClockScope({required this.now, required super.child});

  final ValueNotifier<DateTime> now;

  @override
  bool updateShouldNotify(_ClockScope oldWidget) => oldWidget.now != now;
}
