import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show Colors, Icon, Material;

import '../theme/icons.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// Enhanced error message component with better visual hierarchy
class SnapErrorCard extends StatelessWidget {
  const SnapErrorCard({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.dismissible = true,
    this.onDismiss,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool dismissible;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Container(
      padding: const EdgeInsets.all(SnapSpace.s3),
      decoration: BoxDecoration(
        color: SnapTokens.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SnapRadius.card),
        border: Border.all(
          color: SnapTokens.error.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                SnapIcons.alertCircle,
                size: 20,
                color: SnapTokens.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: SnapType.body.copyWith(
                    color: colors.text,
                    height: 1.4,
                  ),
                ),
              ),
              if (dismissible && onDismiss != null)
                GestureDetector(
                  onTap: onDismiss,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      SnapIcons.close,
                      size: 16,
                      color: colors.label,
                    ),
                  ),
                ),
            ],
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            FButton(
              variant: .outline,
              onPress: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Success message component for positive feedback
class SnapSuccessCard extends StatelessWidget {
  const SnapSuccessCard({
    super.key,
    required this.message,
    this.onDismiss,
  });

  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Container(
      padding: const EdgeInsets.all(SnapSpace.s3),
      decoration: BoxDecoration(
        color: SnapTokens.fasting.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SnapRadius.card),
        border: Border.all(
          color: SnapTokens.fasting.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            SnapIcons.checkCircle,
            size: 20,
            color: SnapTokens.fasting,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: SnapType.body.copyWith(color: colors.text),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  FLucideIcons.x,
                  size: 16,
                  color: colors.label,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Info card for helpful hints and tips
class SnapInfoCard extends StatelessWidget {
  const SnapInfoCard({
    super.key,
    required this.message,
    this.onDismiss,
  });

  final String message;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Container(
      padding: const EdgeInsets.all(SnapSpace.s3),
      decoration: BoxDecoration(
        color: SnapPalette.of(context).meal.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SnapRadius.card),
        border: Border.all(
          color: colors.hairline,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            SnapIcons.info,
            size: 20,
            color: SnapPalette.of(context).meal,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: SnapType.body.copyWith(
                color: colors.text,
                height: 1.4,
              ),
            ),
          ),
          if (onDismiss != null)
            GestureDetector(
              onTap: onDismiss,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  FLucideIcons.x,
                  size: 16,
                  color: colors.label,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Animated toast notification
class SnapToast {
  static void show(
    BuildContext context, {
    required String message,
    IconData? icon,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.of(context);
    final overlayEntry = OverlayEntry(
      builder: (context) => _ToastWidget(
        message: message,
        icon: icon,
        duration: duration,
      ),
    );
    overlay.insert(overlayEntry);
  }
}

class _ToastWidget extends StatefulWidget {
  const _ToastWidget({
    required this.message,
    this.icon,
    required this.duration,
  });

  final String message;
  final IconData? icon;
  final Duration duration;

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
    
    Future.delayed(widget.duration, () {
      if (mounted) {
        _controller.reverse().then((_) {
          if (mounted) {
            _controller.dispose();
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: SnapColors.of(context).recess,
                borderRadius: BorderRadius.circular(SnapRadius.card),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      size: 20,
                      color: SnapPalette.of(context).fasting,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      widget.message,
                      style: SnapType.body,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
