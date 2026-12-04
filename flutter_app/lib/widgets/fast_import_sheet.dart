import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/fast_import.dart';
import '../theme/tokens.dart';

/// Paste a Zero or Fasty CSV, then confirm the fasts that are new.
class FastImportSheet extends StatefulWidget {
  const FastImportSheet({super.key, required this.existingStartMs, required this.gentle, required this.onAdd});

  final List<int> existingStartMs;
  final bool gentle;
  final ValueChanged<List<ImportedFast>> onAdd;

  @override
  State<FastImportSheet> createState() => _FastImportSheetState();
}

class _FastImportSheetState extends State<FastImportSheet> {
  final _csv = TextEditingController();
  List<ImportedFast> _fresh = const [];
  var _preview = '';

  @override
  void dispose() {
    _csv.dispose();
    super.dispose();
  }

  void _look() {
    final rows = FastImport.parse(_csv.text);
    final fresh = FastImport.fresh(rows, widget.existingStartMs);
    setState(() {
      _fresh = fresh;
      _preview = FastImport.preview(added: fresh.length, skipped: rows.length - fresh.length, gentle: widget.gentle);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text('Paste a Zero or Fasty export. Fasts already here are left alone.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        const SizedBox(height: 8),
        FTextField(key: const Key('import-csv'), control: .managed(controller: _csv), label: const Text('CSV'), maxLines: 4),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final raw = constraints.maxWidth;
            final width = raw.isFinite ? (raw - 72).clamp(48.0, raw) : 160.0;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FButton(
                  key: const Key('import-preview'),
                  variant: .outline,
                  onPress: _look,
                  child: SizedBox(width: width, child: const Text('Preview', textAlign: TextAlign.center, maxLines: 2)),
                ),
                FButton(
                  key: const Key('import-add'),
                  variant: .primary,
                  onPress: _fresh.isEmpty
                      ? null
                      : () {
                          widget.onAdd(_fresh);
                          Navigator.of(context).pop();
                        },
                  child: SizedBox(width: width, child: const Text('Add new', textAlign: TextAlign.center, maxLines: 2)),
                ),
              ],
            );
          },
        ),
        if (_preview.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_preview, key: const Key('import-note'), style: SnapType.body),
        ],
      ],
    );
  }
}
