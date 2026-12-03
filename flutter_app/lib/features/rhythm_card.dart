import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../debug_log.dart';
import '../domain/fasting.dart';
import '../domain/rhythm_share.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

class RhythmCard extends StatefulWidget {
  const RhythmCard({
    super.key,
    required this.marks,
    required this.days,
    required this.gentle,
    required this.faith,
    this.feels = const [],
  });

  final List<DayMark> marks;
  final List<DateTime> days;
  final bool gentle;
  final bool faith;
  final List<String> feels;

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
      final image = await object.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/snapfast-rhythm-${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());
      if (mounted) setState(() => note = 'Saved a rhythm card on this phone.');
    } catch (error) {
      debugNote('rhythm card', error);
      if (mounted) setState(() => note = 'Could not save the rhythm card.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RepaintBoundary(
            key: boundary,
            child: RhythmShareArt(marks: widget.marks, days: widget.days, gentle: widget.gentle, faith: widget.faith, feels: widget.feels),
          ),
          const SizedBox(height: SnapSpace.s3),
          SnapButton(variant: .outline, onPress: _save, label: 'Save card'),
          if (note != null) Padding(padding: const EdgeInsets.only(top: SnapSpace.s2), child: Text(note!, style: SnapType.label.copyWith(color: SnapColors.of(context).label))),
        ],
      ),
    );
  }
}

class RhythmShareArt extends StatelessWidget {
  const RhythmShareArt({
    super.key,
    required this.marks,
    required this.days,
    required this.gentle,
    required this.faith,
    this.feels = const [],
  });

  final List<DayMark> marks;
  final List<DateTime> days;
  final bool gentle;
  final bool faith;
  final List<String> feels;

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final shownMarks = RhythmShare.tail(marks);
    final shownDays = RhythmShare.tail(days);
    final copy = RhythmShare.card(marks: shownMarks, days: shownDays, feels: feels, gentle: gentle, faith: faith);
    final calm = gentle || faith;
    final rest = colors.dark ? SnapTokens.pause : SnapTokens.pauseLight;
    return DecoratedBox(
      key: const Key('rhythm-art'),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(SnapRadius.recess),
        border: Border.all(color: colors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: palette.fasting, shape: BoxShape.circle)),
              const SizedBox(width: SnapSpace.s2),
              Expanded(child: Text(copy.title, style: SnapType.sectionTitle.copyWith(color: colors.text))),
            ],
          ),
          if (!calm && shownDays.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(_span(shownDays), style: SnapType.figures(SnapType.caption.copyWith(color: colors.label))),
          ],
          const SizedBox(height: 8),
          Semantics(
            label: calm ? 'Filled stones kept a rhythm. Slate stones are rest days.' : HeatStrip.summary(shownMarks, hideCounts: false),
            child: Row(
              children: [
                for (var i = 0; i < shownMarks.length; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Text(_letters[shownDays.length > i ? shownDays[i].weekday - 1 : i], style: SnapType.caption.copyWith(color: colors.label)),
                        const SizedBox(height: 4),
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: shownMarks[i] == DayMark.good ? palette.fasting : rest,
                            shape: BoxShape.circle,
                            border: Border.all(color: shownMarks[i] == DayMark.good ? palette.fasting : colors.hairline),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(copy.well, style: SnapType.body.copyWith(color: colors.text)),
          if (copy.pattern.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(copy.pattern, style: SnapType.label.copyWith(color: colors.label)),
          ],
          const SizedBox(height: 4),
          Text(copy.feel, key: const Key('rhythm-feel'), style: SnapType.body.copyWith(color: colors.text)),
        ],
      ),
    );
  }

  String _span(List<DateTime> shown) {
    String one(DateTime day) => '${_months[day.month - 1]} ${day.day}';
    if (shown.length == 1) return one(shown.first);
    return '${one(shown.first)} – ${one(shown.last)}';
  }
}
