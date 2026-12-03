import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../theme/icons.dart';
import '../theme/tokens.dart';

/// Actionable error card for failed reads, lookups, and searches.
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
