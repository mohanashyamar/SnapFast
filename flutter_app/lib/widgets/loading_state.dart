import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import 'snap_scene.dart';

/// Enhanced loading states with consistent visual language
class SnapLoading extends StatelessWidget {
  const SnapLoading({
    super.key,
    this.message,
    this.size = 48,
  });

  final String? message;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: message ?? 'Loading',
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: _PulseLoader(color: SnapPalette.of(context).fasting),
            ),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(
                message!,
                style: SnapType.caption.copyWith(
                  color: SnapColors.of(context).label,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PulseLoader extends StatefulWidget {
  const _PulseLoader({required this.color});

  final Color color;

  @override
  State<_PulseLoader> createState() => _PulseLoaderState();
}

class _PulseLoaderState extends State<_PulseLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: SnapMotion.long,
    );
    _animation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: SnapMotion.standard),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (SnapMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          painter: _PulsePainter(
            color: widget.color.withValues(alpha: _animation.value),
          ),
        );
      },
    );
  }
}

class _PulsePainter extends CustomPainter {
  const _PulsePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.3;
    
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: const [0.5, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_PulsePainter oldDelegate) => oldDelegate.color != color;
}

/// A still placeholder. It does not animate, so a test can settle.
class SnapSkeleton extends StatelessWidget {
  const SnapSkeleton({super.key, this.lines = 3});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final color = SnapColors.of(context).hairline;
    return Semantics(
      label: 'Loading',
      child: Skeletonizer(
        key: const Key('snap-skeleton'),
        enabled: true,
        effect: SolidColorEffect(color: color),
        ignoreContainers: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < lines; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Bone.text(width: i == lines - 1 ? 160 : double.infinity),
              ),
          ],
        ),
      ),
    );
  }
}

/// Empty state with one clear next action.
class SnapEmptyState extends StatelessWidget {
  const SnapEmptyState({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.icon,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(SnapSpace.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SnapMark(size: 84),
          const SizedBox(height: SnapSpace.s3),
          if (icon != null) ...[
            Icon(
              icon!,
              size: 28,
              color: colors.label.withValues(alpha: 0.5),
            ),
            const SizedBox(height: SnapSpace.s3),
          ],
          Text(
            message,
            style: SnapType.body.copyWith(color: colors.label),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: SnapSpace.s4),
          FButton(
            onPress: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
