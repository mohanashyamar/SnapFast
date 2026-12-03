import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../theme/icons.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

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
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _animation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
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

/// Skeleton loading state for content placeholders
class SnapSkeleton extends StatefulWidget {
  const SnapSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<SnapSkeleton> createState() => _SnapSkeletonState();
}

class _SnapSkeletonState extends State<SnapSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      label: 'Loading content',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  colors.recess,
                  colors.recess.withValues(alpha: 0.5),
                  colors.recess,
                ],
                stops: [
                  (_controller.value - 0.3).clamp(0, 1),
                  _controller.value,
                  (_controller.value + 0.3).clamp(0, 1),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Enhanced empty state component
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
          if (icon != null) ...[
            Icon(
              icon!,
              size: 64,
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
