import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show InputBorder, InputDecoration, TextField;

import '../theme/icons.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';

/// Enhanced text field with better validation and feedback
class EnhancedTextField extends StatefulWidget {
  const EnhancedTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.validator,
    this.keyboardType,
    this.maxLength,
    this.suffix,
    this.prefix,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int? maxLength;
  final Widget? suffix;
  final Widget? prefix;
  final bool enabled;

  @override
  State<EnhancedTextField> createState() => _EnhancedTextFieldState();
}

class _EnhancedTextFieldState extends State<EnhancedTextField> {
  String? _errorText;
  var _isFocused = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_validate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_validate);
    super.dispose();
  }

  void _validate() {
    if (widget.validator == null) return;
    final error = widget.validator!(widget.controller.text);
    if (error != _errorText) {
      setState(() => _errorText = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final hasError = _errorText != null && _errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: widget.enabled ? colors.recess : colors.recess.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError
                  ? SnapTokens.error
                  : _isFocused
                      ? SnapPalette.of(context).fasting
                      : colors.hairline,
              width: _isFocused ? 1.5 : 1,
            ),
          ),
          child: Focus(
            onFocusChange: (focused) {
              setState(() => _isFocused = focused);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  if (widget.prefix != null) ...[
                    widget.prefix!,
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      enabled: widget.enabled,
                      keyboardType: widget.keyboardType,
                      maxLength: widget.maxLength,
                      style: SnapType.body,
                      decoration: InputDecoration(
                        hintText: widget.hint,
                        hintStyle: SnapType.body.copyWith(
                          color: colors.label,
                        ),
                        border: InputBorder.none,
                        counterText: '',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  if (widget.suffix != null) ...[
                    const SizedBox(width: 8),
                    widget.suffix!,
                  ],
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              children: [
                const Icon(
                  SnapIcons.alertCircle,
                  size: 14,
                  color: SnapTokens.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _errorText!,
                    style: SnapType.caption.copyWith(
                      color: SnapTokens.error,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Number input with increment/decrement buttons
class NumberInput extends StatelessWidget {
  const NumberInput({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.min = 0,
    this.max,
    this.step = 1,
    this.unit,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final String label;
  final int min;
  final int? max;
  final int step;
  final String? unit;

  void _increment() {
    final newValue = value + step;
    if (max == null || newValue <= max!) {
      onChanged(newValue);
    }
  }

  void _decrement() {
    final newValue = value - step;
    if (newValue >= min) {
      onChanged(newValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final canIncrement = max == null || value < max!;
    final canDecrement = value > min;

    return Semantics(
      label: '$label, $value${unit ?? ''}',
      hint: 'Swipe or use buttons to adjust',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.recess,
          borderRadius: BorderRadius.circular(SnapRadius.card),
          border: Border.all(color: colors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: SnapType.caption.copyWith(color: colors.label),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _Button(
                  icon: FLucideIcons.minus,
                  onPress: canDecrement ? _decrement : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Center(
                    child: Text(
                      '$value${unit ?? ''}',
                      style: SnapType.figures(SnapType.body.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                      )),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _Button(
                  icon: FLucideIcons.plus,
                  onPress: canIncrement ? _increment : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.icon, required this.onPress});

  final IconData icon;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final enabled = onPress != null;

    return GestureDetector(
      onTap: onPress,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: enabled
              ? SnapPalette.of(context).fasting.withValues(alpha: 0.15)
              : colors.recess,
          shape: BoxShape.circle,
          border: Border.all(
            color: enabled
                ? SnapPalette.of(context).fasting.withValues(alpha: 0.3)
                : colors.hairline,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: enabled
              ? SnapPalette.of(context).fasting
              : colors.label.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}

/// Slider with visual feedback
class EnhancedSlider extends StatefulWidget {
  const EnhancedSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.formatValue,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final String label;
  final double min;
  final double max;
  final int? divisions;
  final String Function(double)? formatValue;

  @override
  State<EnhancedSlider> createState() => _EnhancedSliderState();
}

class _EnhancedSliderState extends State<EnhancedSlider> {
  var _dragging = false;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final formatter = widget.formatValue ?? (v) => v.toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.label,
              style: SnapType.caption.copyWith(color: colors.label),
            ),
            Text(
              formatter(widget.value),
              style: SnapType.figures(SnapType.body.copyWith(
                fontWeight: FontWeight.w600,
                color: _dragging ? palette.fasting : colors.text,
              )),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onHorizontalDragStart: (_) {
            setState(() => _dragging = true);
          },
          onHorizontalDragEnd: (_) {
            setState(() => _dragging = false);
          },
          onHorizontalDragUpdate: (details) {
            final RenderBox box = context.findRenderObject() as RenderBox;
            final width = box.size.width;
            final progress = (details.localPosition.dx / width).clamp(0.0, 1.0);
            final newValue = widget.min + (widget.max - widget.min) * progress;
            widget.onChanged(newValue.clamp(widget.min, widget.max));
          },
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: colors.recess,
              borderRadius: BorderRadius.circular(SnapRadius.pill),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor:
                        ((widget.value - widget.min) / (widget.max - widget.min))
                            .clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.fasting.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(SnapRadius.pill),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment(
                    ((widget.value - widget.min) / (widget.max - widget.min))
                            .clamp(0.0, 1.0) *
                            2 -
                        1,
                    0,
                  ),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: palette.fasting,
                      shape: BoxShape.circle,
                      boxShadow: _dragging
                          ? [
                              BoxShadow(
                                color: palette.fasting.withValues(alpha: 0.4),
                                blurRadius: 8,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
