import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../debug_log.dart';
import '../domain/fasting.dart';
import '../domain/rhythm.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

class RhythmCard extends StatefulWidget {
  const RhythmCard({super.key, required this.marks, required this.days, required this.gentle, required this.faith});

  final List<DayMark> marks;
  final List<DateTime> days;
  final bool gentle;
  final bool faith;

  @override
  State<RhythmCard> createState() => _RhythmCardState();
}

class _RhythmCardState extends State<RhythmCard> {
  final boundary = GlobalKey();
  String? note;

  Future<void> _save() async {
    final context = boundary.currentContext;
    final object = context?.findRenderObject();
    if (object is! RenderRepaintBoundary) return;
    try {
      final image = await object.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/snapfast-rhythm.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      if (mounted) setState(() => note = 'Saved a rhythm card on this phone.');
    } catch (error) {
      debugNote('rhythm card', error);
      if (mounted) setState(() => note = 'Could not save the rhythm card.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final recap = RhythmRules.week(marks: widget.marks, days: widget.days, gentle: widget.gentle, faith: widget.faith);
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Weekly rhythm', style: SnapType.sectionTitle),
          const SizedBox(height: 8),
          RepaintBoundary(
            key: boundary,
            child: widget.faith
                ? Text(recap.well, style: SnapType.body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        label: widget.gentle ? 'Filled stones kept a rhythm. Slate stones are rest days.' : HeatStrip.summary(widget.marks.take(7).toList(), hideCounts: false),
                        child: Row(
                          children: [
                            for (final mark in widget.marks.take(7))
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(color: mark == DayMark.good ? SnapTokens.fasting : SnapTokens.pause, shape: BoxShape.circle),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(recap.well, style: SnapType.body),
                      if (!widget.gentle) ...[
                        const SizedBox(height: 4),
                        Text(recap.pattern, style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
                        const SizedBox(height: 4),
                        Text(recap.idea, style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
                      ] else ...[
                        const SizedBox(height: 4),
                        Text(recap.pattern, style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
                        const SizedBox(height: 4),
                        Text(recap.idea, style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 8),
          SnapButton(variant: .outline, onPress: _save, label: 'Save card'),
          if (note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note!, style: SnapType.label.copyWith(color: SnapColors.of(context).label))),
        ],
      ),
    );
  }
}
