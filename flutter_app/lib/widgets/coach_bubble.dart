import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/coach.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

class CoachAction extends StatelessWidget {
  const CoachAction({super.key, required this.label, required this.onPress, this.filled = true});

  final String label;
  final VoidCallback? onPress;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final enabled = onPress != null;
    final ink = filled && enabled ? palette.ink : colors.text;
    final wash = filled && enabled ? palette.fasting : colors.card;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onPress,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: wash,
            borderRadius: BorderRadius.circular(SnapRadius.recess),
            border: Border.all(color: colors.hairline),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s3, vertical: SnapSpace.s2),
              child: Center(
                child: Text(label, textAlign: TextAlign.center, style: SnapType.body.copyWith(color: ink)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CoachBubble extends StatelessWidget {
  const CoachBubble({super.key, required this.role, required this.text});

  final String role;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final user = role == 'user';
    final support = role == 'support';
    final wash = user ? palette.fasting : colors.card;
    final ink = user ? palette.ink : colors.text;
    final label = user ? CoachCopy.youSaid(text) : support ? text : CoachCopy.coachSaid(text);
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.86),
        child: Semantics(
          label: label,
          excludeSemantics: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: wash,
              borderRadius: BorderRadius.circular(SnapRadius.recess),
              border: Border.all(color: user ? palette.fasting : colors.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.all(SnapSpace.s3),
              child: support
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(FLucideIcons.shield, size: SnapIcon.row, color: colors.notice),
                        const SizedBox(width: SnapSpace.s2),
                        Expanded(child: Text(text, style: SnapType.body.copyWith(color: ink))),
                      ],
                    )
                  : Text(text, style: SnapType.body.copyWith(color: ink)),
            ),
          ),
        ),
      ),
    );
  }
}

class CoachTyping extends StatelessWidget {
  const CoachTyping({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        label: CoachCopy.typing,
        excludeSemantics: true,
        child: DecoratedBox(
          key: const Key('coach-typing'),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(SnapRadius.recess),
            border: Border.all(color: colors.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s3),
            child: Text('...', style: SnapType.body.copyWith(color: colors.label)),
          ),
        ),
      ),
    );
  }
}

class CoachBanner extends StatelessWidget {
  const CoachBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      label: text,
      child: HairlineCard(
        padding: const EdgeInsets.all(SnapSpace.s3),
        child: Text(text, style: SnapType.body.copyWith(color: colors.text)),
      ),
    );
  }
}

class CoachComposer extends StatelessWidget {
  const CoachComposer({super.key, required this.controller, required this.focusNode, required this.onSend});

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: CoachCopy.inputLabel,
          textField: true,
          child: HairlineCard(
            padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s3, vertical: SnapSpace.s2),
            child: EditableText(
              key: const Key('coach-input'),
              controller: controller,
              focusNode: focusNode,
              style: SnapType.body.copyWith(color: colors.text),
              cursorColor: SnapPalette.of(context).fasting,
              backgroundCursorColor: colors.card,
              maxLines: 3,
              minLines: 1,
              keyboardType: TextInputType.text,
              onSubmitted: onSend == null ? null : (_) => onSend!(),
            ),
          ),
        ),
        const SizedBox(height: SnapSpace.s2),
        CoachAction(key: const Key('coach-send'), label: CoachCopy.send, onPress: onSend),
      ],
    );
  }
}
