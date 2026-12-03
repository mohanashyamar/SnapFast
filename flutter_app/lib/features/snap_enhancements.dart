import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../theme/icons.dart';
import '../theme/tokens.dart';
import '../widgets/enhanced_feedback.dart';
import '../widgets/loading_state.dart';

/// Branded wait state while a plate is read.
class SnapAnalyzingState extends StatelessWidget {
  const SnapAnalyzingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const SnapLoading(
      message: 'Reading the plate. This usually takes a few seconds.',
      size: 36,
    );
  }
}

/// Failure card with retry, and an optional jump to the barcode scanner.
class SnapErrorState extends StatelessWidget {
  const SnapErrorState({
    super.key,
    required this.message,
    required this.onRetry,
    this.onUseBarcode,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onUseBarcode;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SnapErrorCard(
          message: message,
          actionLabel: 'Retry',
          onAction: onRetry,
          dismissible: false,
        ),
        if (onUseBarcode != null) ...[
          const SizedBox(height: 8),
          FButton(
            variant: .outline,
            onPress: onUseBarcode,
            child: const Text('Try barcode'),
          ),
        ],
      ],
    );
  }
}

/// Holds a weak photo until the person retakes or continues.
class PhotoQualityWarning extends StatelessWidget {
  const PhotoQualityWarning({
    super.key,
    required this.issue,
    required this.onRetake,
    required this.onContinue,
    this.continueEnabled = true,
  });

  final String issue;
  final VoidCallback onRetake;
  final VoidCallback onContinue;
  final bool continueEnabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SnapTokens.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SnapTokens.error),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(SnapIcons.alertCircle, size: 20, color: SnapTokens.error),
              SizedBox(width: 8),
              Text('Photo quality', style: SnapType.body),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            issue,
            style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FButton(
                  variant: .outline,
                  onPress: onRetake,
                  child: const Text('Retake'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FButton(
                  onPress: continueEnabled ? onContinue : null,
                  child: const Text('Analyze anyway'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
