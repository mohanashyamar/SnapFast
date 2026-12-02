import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';

/// Rebuilds once a second on a phone. Widget tests set `FLUTTER_TEST`, so they keep a fixed clock.
class LiveClock extends StatefulWidget {
  const LiveClock({super.key, required this.builder, this.now});

  final DateTime? now;
  final Widget Function(DateTime now) builder;

  @override
  State<LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<LiveClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.now == null && Platform.environment['FLUTTER_TEST'] != 'true') {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(widget.now ?? DateTime.now());
}
