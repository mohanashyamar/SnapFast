import 'package:flutter/widgets.dart';

import '../data/db.dart';
import '../debug_log.dart';
import 'snap_guard.dart';

/// Paints a first frame while the database opens. A failure stays on a humble note.
class LogGate extends StatefulWidget {
  const LogGate({super.key, required this.opening, required this.ready, this.onFrame});

  final Future<SnapFastDb> opening;
  final Widget Function(SnapFastDb db) ready;
  final VoidCallback? onFrame;

  static const waiting = 'Opening your log.';
  static const failed = 'Your log needs a moment.';

  @override
  State<LogGate> createState() => _LogGateState();
}

class _LogGateState extends State<LogGate> {
  SnapFastDb? _db;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.onFrame != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onFrame!();
      });
    }
    widget.opening.then((db) {
      if (!mounted) return;
      setState(() => _db = db);
    }, onError: (Object error) {
      debugNote('database', error);
      if (!mounted) return;
      setState(() => _failed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final db = _db;
    if (db != null) return widget.ready(db);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SnapErrorFallback(note: _failed ? LogGate.failed : LogGate.waiting),
    );
  }
}
