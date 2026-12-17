import 'package:flutter/foundation.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../platform/health_share.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// Heart drawn in code. Apple Health on iOS, Health Connect everywhere else.
class HealthMark extends StatelessWidget {
  const HealthMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: HealthMarkPainter(
        accent: palette.fasting,
        ink: palette.ink,
        apple: defaultTargetPlatform == TargetPlatform.iOS,
      ),
    );
  }
}

class HealthMarkPainter extends CustomPainter {
  HealthMarkPainter({required this.accent, required this.ink, required this.apple});

  final Color accent;
  final Color ink;
  final bool apple;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.drawCircle(size.center(Offset.zero), side / 2, Paint()..color = accent.withValues(alpha: 0.18));
    canvas.drawPath(_heart(size), Paint()..color = accent);
    if (apple) return;
    final link = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = side * 0.045
      ..strokeCap = StrokeCap.round;
    final center = size.center(Offset.zero);
    canvas.drawCircle(center + Offset(-side * 0.08, -side * 0.02), side * 0.07, link);
    canvas.drawCircle(center + Offset(side * 0.08, side * 0.06), side * 0.07, link);
  }

  Path _heart(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(w * 0.50, h * 0.74)
      ..cubicTo(w * 0.18, h * 0.52, w * 0.16, h * 0.28, w * 0.32, h * 0.24)
      ..cubicTo(w * 0.42, h * 0.21, w * 0.48, h * 0.30, w * 0.50, h * 0.36)
      ..cubicTo(w * 0.52, h * 0.30, w * 0.58, h * 0.21, w * 0.68, h * 0.24)
      ..cubicTo(w * 0.84, h * 0.28, w * 0.82, h * 0.52, w * 0.50, h * 0.74)
      ..close();
  }

  @override
  bool shouldRepaint(HealthMarkPainter oldDelegate) => oldDelegate.accent != accent || oldDelegate.ink != ink || oldDelegate.apple != apple;
}

/// Card surface with a soft palette glow. No offset ledge.
class HealthGlowCard extends StatelessWidget {
  const HealthGlowCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(SnapRadius.card),
        border: Border.all(color: palette.fasting.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(color: palette.fasting.withValues(alpha: colors.dark ? 0.22 : 0.16), blurRadius: 28, offset: Offset.zero),
        ],
      ),
      child: Padding(padding: const EdgeInsets.all(SnapSpace.s4), child: child),
    );
  }
}

class HealthKindRow extends StatelessWidget {
  const HealthKindRow({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String body;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(icon, size: SnapIcon.row, color: palette.fasting),
              const SizedBox(width: SnapSpace.s3),
              Expanded(child: Text(title, style: SnapType.body.copyWith(color: colors.text))),
              Material(
                type: MaterialType.transparency,
                child: Switch(
                  value: value,
                  onChanged: onChanged,
                  thumbColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) return palette.ink;
                    return colors.card;
                  }),
                  trackColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) return palette.fasting;
                    return colors.sheet;
                  }),
                  trackOutlineColor: WidgetStateProperty.all(palette.fasting.withValues(alpha: 0.35)),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: SnapIcon.row + SnapSpace.s3),
          child: Text(body, style: SnapType.caption.copyWith(color: colors.label)),
        ),
      ],
    );
  }
}

/// Fasting stays on the phone. Palette wash and an info icon, not a grey recess.
class HealthFastNote extends StatelessWidget {
  const HealthFastNote({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.fasting.withValues(alpha: colors.dark ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(SnapRadius.recess),
        border: Border.all(color: palette.fasting.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnapSpace.s3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(FLucideIcons.info, size: SnapIcon.row, color: palette.fasting),
            const SizedBox(width: SnapSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(HealthShareCopy.fastTitle, style: SnapType.body.copyWith(color: colors.text)),
                  const SizedBox(height: SnapSpace.s1),
                  Text(HealthShareCopy.fastBody, style: SnapType.caption.copyWith(color: colors.label)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HealthWhyRow extends StatefulWidget {
  const HealthWhyRow({super.key});

  @override
  State<HealthWhyRow> createState() => _HealthWhyRowState();
}

class _HealthWhyRowState extends State<HealthWhyRow> {
  var open = false;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          key: const Key('health-why'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => open = !open),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                Expanded(child: Text(HealthShareCopy.whyTitle, style: SnapType.body.copyWith(color: colors.text))),
                Icon(open ? FLucideIcons.chevronUp : FLucideIcons.chevronDown, size: SnapIcon.row, color: palette.fasting),
              ],
            ),
          ),
        ),
        if (open) Text(HealthShareCopy.whyBody, style: SnapType.caption.copyWith(color: colors.label)),
      ],
    );
  }
}

class HealthTextAction extends StatelessWidget {
  const HealthTextAction({super.key, required this.label, required this.onPress, this.destructive = false});

  final String label;
  final VoidCallback? onPress;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    final color = destructive ? colors.error : palette.fasting;
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: Material(
        type: MaterialType.transparency,
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: color,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.centerLeft,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: onPress,
          child: Text(label, style: SnapType.body.copyWith(color: color)),
        ),
      ),
    );
  }
}

class HealthChip extends StatelessWidget {
  const HealthChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: palette.fasting, borderRadius: BorderRadius.circular(SnapRadius.pill)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(label, style: SnapType.caption.copyWith(color: palette.ink)),
      ),
    );
  }
}

Future<bool> confirmHealthDelete(BuildContext context) async {
  final colors = SnapColors.of(context);
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: colors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SnapRadius.card)),
      title: Text(HealthShareCopy.deleteAsk, style: SnapType.sectionTitle.copyWith(color: colors.text)),
      content: Text(HealthShareCopy.deleteHint, style: SnapType.body.copyWith(color: colors.text)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(HealthShareCopy.notNow, style: TextStyle(color: colors.text)),
        ),
        TextButton(
          key: const Key('health-delete-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(HealthShareCopy.deleteData, style: TextStyle(color: colors.error)),
        ),
      ],
    ),
  );
  return answer ?? false;
}
