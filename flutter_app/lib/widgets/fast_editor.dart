import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/fast_log.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

class FastEditor extends StatefulWidget {
  const FastEditor({
    super.key,
    required this.start,
    required this.end,
    required this.now,
    required this.gentle,
    required this.faith,
    required this.gentleSupport,
    required this.plannedHours,
    required this.others,
    required this.onSave,
    this.feel,
    this.note = '',
  });

  final DateTime start;
  final DateTime end;
  final DateTime now;
  final bool gentle;
  final bool faith;
  final bool gentleSupport;
  final int plannedHours;
  final List<FastWindow> others;
  final FastFeel? feel;
  final String note;
  final ValueChanged<FastEdit> onSave;

  @override
  State<FastEditor> createState() => _FastEditorState();
}

class _FastEditorState extends State<FastEditor> {
  late DateTime start;
  late DateTime end;
  FastFeel? feel;
  late final TextEditingController note;

  @override
  void initState() {
    super.initState();
    start = widget.start;
    end = widget.end;
    feel = widget.feel;
    note = TextEditingController(text: widget.note);
    note.addListener(_onNote);
  }

  void _onNote() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    note.removeListener(_onNote);
    note.dispose();
    super.dispose();
  }

  FastEditResult get _result => FastLog.validate(
        start: start,
        end: end,
        now: widget.now,
        gentleSupport: widget.gentleSupport,
        plannedHours: widget.plannedHours,
        others: widget.others,
        feel: feel,
        note: note.text,
      );

  void _shift(bool startSide, Duration delta) {
    setState(() {
      if (startSide) {
        start = start.add(delta);
      } else {
        end = end.add(delta);
      }
    });
  }

  String _clock(DateTime time) {
    final month = time.month.toString().padLeft(2, '0');
    final day = time.day.toString().padLeft(2, '0');
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '${time.year}-$month-$day $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final quiet = widget.gentle || widget.faith;
    final prompt = FastTone.prompt(gentle: widget.gentle, faith: widget.faith);
    return SingleChildScrollView(
      physics: SnapScroll.physics,
      padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Text(prompt, style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
        const SizedBox(height: SnapSpace.s3),
        const MicroLabel('Feel'),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            for (final choice in FastFeel.values)
              PillButton(
                key: Key('fast-feel-${choice.name}'),
                label: FastTone.feelLabel(choice, faith: widget.faith),
                selected: feel == choice,
                onPress: () => setState(() => feel = feel == choice ? null : choice),
              ),
          ],
        ),
        const SizedBox(height: SnapSpace.s3),
        FTextField(
          control: .managed(controller: note),
          label: Text(FastTone.noteLabel(gentle: widget.gentle, faith: widget.faith)),
        ),
        const SizedBox(height: SnapSpace.s4),
        const MicroLabel('Start'),
        const SizedBox(height: SnapSpace.s2),
        if (!quiet) Text(_clock(start), style: SnapType.figures(SnapType.body)),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            FButton(key: const Key('fast-start-earlier'), variant: .outline, onPress: () => _shift(true, const Duration(minutes: -30)), child: const Text('Earlier')),
            FButton(key: const Key('fast-start-later'), variant: .outline, onPress: () => _shift(true, const Duration(minutes: 30)), child: const Text('Later')),
          ],
        ),
        const SizedBox(height: SnapSpace.s4),
        const MicroLabel('End'),
        const SizedBox(height: SnapSpace.s2),
        if (!quiet) Text(_clock(end), style: SnapType.figures(SnapType.body)),
        const SizedBox(height: SnapSpace.s2),
        Wrap(
          spacing: SnapSpace.s2,
          runSpacing: SnapSpace.s2,
          children: [
            FButton(key: const Key('fast-end-earlier'), variant: .outline, onPress: () => _shift(false, const Duration(minutes: -30)), child: const Text('Earlier')),
            FButton(key: const Key('fast-end-later'), variant: .outline, onPress: () => _shift(false, const Duration(minutes: 30)), child: const Text('Later')),
          ],
        ),
        if (result.issue != null) ...[
          const SizedBox(height: SnapSpace.s3),
          Text(
            FastTone.issue(result.issue!, gentle: widget.gentle, faith: widget.faith),
            key: const Key('fast-issue'),
            style: SnapType.body.copyWith(color: SnapColors.of(context).notice),
          ),
        ],
        const SizedBox(height: SnapSpace.s4),
        SnapButton(
          key: const Key('fast-save'),
          label: 'Save fast',
          onPress: result.edit == null ? null : () => widget.onSave(result.edit!),
        ),
        ],
      ),
    );
  }
}
