import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show CircularProgressIndicator;

import '../platform/haptics.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

/// Enhanced pill button with better accessibility and visual states
class EnhancedPillButton extends StatefulWidget {
  const EnhancedPillButton({
    super.key,
    required this.label,
    required this.onPress,
    this.selected = false,
    this.enabled = true,
    this.leadingIcon,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPress;
  final bool selected;
  final bool enabled;
  final IconData? leadingIcon;
  final String? semanticLabel;

  @override
  State<EnhancedPillButton> createState() => _EnhancedPillButtonState();
}

class _EnhancedPillButtonState extends State<EnhancedPillButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(_) {
    if (!widget.enabled || !HapticsService.motionAllowed(context)) return;
    _controller.forward();
  }

  void _handleTapUp(_) {
    if (!widget.enabled || !HapticsService.motionAllowed(context)) return;
    _controller.reverse();
  }

  void _handleTapCancel() {
    if (!widget.enabled) return;
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final motion = HapticsService.motionAllowed(context);
    
    final backgroundColor = widget.selected
        ? palette.fasting.withValues(alpha: 0.15)
        : colors.recess;
    
    final foregroundColor = widget.selected
        ? palette.fasting
        : colors.text;

    return Semantics(
      button: true,
      selected: widget.selected,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: _handleTapDown,
        onTapUp: _handleTapUp,
        onTapCancel: _handleTapCancel,
        onTap: widget.enabled ? widget.onPress : null,
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: child,
            );
          },
          child: AnimatedContainer(
            duration: motion ? const Duration(milliseconds: 200) : Duration.zero,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            decoration: BoxDecoration(
              color: widget.enabled
                  ? backgroundColor
                  : colors.recess.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(SnapRadius.pill),
              border: Border.all(
                color: widget.selected
                    ? palette.fasting.withValues(alpha: 0.3)
                    : colors.hairline,
                width: widget.selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.leadingIcon != null) ...[
                  Icon(
                    widget.leadingIcon,
                    size: 16,
                    color: widget.enabled
                        ? foregroundColor
                        : colors.label.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  widget.label,
                  style: SnapType.caption.copyWith(
                    color: widget.enabled
                        ? foregroundColor
                        : colors.label.withValues(alpha: 0.5),
                    fontWeight:
                        widget.selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Enhanced action button with loading state
class EnhancedActionButton extends StatelessWidget {
  const EnhancedActionButton({
    super.key,
    required this.label,
    required this.onPress,
    this.variant = .primary,
    this.loading = false,
    this.enabled = true,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPress;
  final FButtonVariant variant;
  final bool loading;
  final bool enabled;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveEnabled = enabled && !loading;
    
    return Semantics(
      button: true,
      enabled: effectiveEnabled,
      label: loading ? 'Loading, ${semanticLabel ?? label}' : semanticLabel ?? label,
      excludeSemantics: true,
      child: FButton(
        variant: variant,
        onPress: effectiveEnabled ? onPress : null,
        child: loading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    SnapColors.of(context).text.withValues(alpha: 0.7),
                  ),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Chip button with count badge
class ChipButton extends StatelessWidget {
  const ChipButton({
    super.key,
    required this.label,
    required this.onPress,
    this.count,
    this.selected = false,
  });

  final String label;
  final VoidCallback onPress;
  final int? count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);

    return TapTarget(
      onTap: onPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? palette.fasting.withValues(alpha: 0.15)
              : colors.recess,
          borderRadius: BorderRadius.circular(SnapRadius.pill),
          border: Border.all(
            color: selected
                ? palette.fasting.withValues(alpha: 0.3)
                : colors.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: SnapType.caption.copyWith(
                color: selected ? palette.fasting : colors.text,
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.fasting.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: SnapType.caption.copyWith(
                    fontSize: 11,
                    color: palette.fasting,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
