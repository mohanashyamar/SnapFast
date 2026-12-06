import 'package:flutter/widgets.dart';

/// Shared motion. Position may spring. Colour and opacity stay on curves that do not overshoot.
class SnapMotion {
  const SnapMotion._();

  static const short = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 300);
  static const long = Duration(milliseconds: 720);

  /// Material 3 standard easing.
  static const standard = Cubic(0.2, 0, 0, 1);

  /// Emphasized decelerate, for something arriving.
  static const enter = Cubic(0.05, 0.7, 0.1, 1);

  /// Accelerate, for something leaving.
  static const exit = Cubic(0.3, 0, 0.8, 0.15);

  /// The shipped dial sweep.
  static const hero = Curves.easeOutCubic;

  /// Default spatial move. Ratio about 0.74.
  static const settle = SpringDescription(mass: 1, stiffness: 220, damping: 22);

  /// Water vessel. Ratio about 0.51.
  static const slosh = SpringDescription(mass: 1, stiffness: 140, damping: 12);

  /// Slow reveals and sheets. Ratio about 0.84.
  static const reveal = SpringDescription(mass: 1, stiffness: 90, damping: 16);

  /// Small pops. Ratio about 0.6.
  static const quickSpring = SpringDescription(mass: 1, stiffness: 800, damping: 33.94);

  /// Colour and opacity. Ratio 1, so it does not overshoot.
  static const effects = SpringDescription(mass: 1, stiffness: 1600, damping: 80);

  /// Tests pin this so the suite stays still. Null follows the platform.
  static bool? debugReduce;

  /// True when Android removes animations or iOS asks for Reduce Motion.
  static bool reduced(BuildContext context) {
    final forced = debugReduce;
    if (forced != null) return forced;
    final query = MediaQuery.maybeOf(context);
    if (query == null) return false;
    return query.disableAnimations || query.reduceMotion;
  }

  static Duration span(BuildContext context, Duration duration) => reduced(context) ? Duration.zero : duration;
}

/// Scales a primary control while it is held. Reduced motion stays at full size.
class SnapPress extends StatefulWidget {
  const SnapPress({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<SnapPress> createState() => _SnapPressState();
}

class _SnapPressState extends State<SnapPress> {
  var _down = false;

  void _set(bool down) {
    if (!widget.enabled || SnapMotion.reduced(context)) return;
    if (_down == down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.97 : 1,
        duration: SnapMotion.span(context, SnapMotion.short),
        curve: SnapMotion.standard,
        child: widget.child,
      ),
    );
  }
}
