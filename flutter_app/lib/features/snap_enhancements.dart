import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/vision.dart';
import '../theme/icons.dart';
import '../theme/tokens.dart';
import '../widgets/enhanced_feedback.dart';
import '../widgets/loading_state.dart';

/// Shown when the plate cannot be read and the photo should stay.
const snapOfflineNote = 'You are offline. The photo is still here.';
const snapLookupNote = 'The lookup did not finish. The photo is still here.';
const snapQuotaNote = 'Today\'s analysis is used up. The photo is still here.';

/// True when the estimate should not open the editor yet.
bool snapHoldPhoto(MealVisionStatus status) {
  return status == MealVisionStatus.offline ||
      status == MealVisionStatus.failed ||
      status == MealVisionStatus.unavailable ||
      status == MealVisionStatus.rate ||
      status == MealVisionStatus.quota;
}

String snapFailureNote(MealVisionStatus status) {
  return switch (status) {
    MealVisionStatus.offline => snapOfflineNote,
    MealVisionStatus.quota => snapQuotaNote,
    _ => snapLookupNote,
  };
}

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
    this.onManual,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onUseBarcode;
  final VoidCallback? onManual;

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
        if (onManual != null) ...[
          const SizedBox(height: 8),
          FButton(
            variant: .outline,
            onPress: onManual,
            child: const Text('Enter by hand'),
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
          FButton(
            variant: .outline,
            onPress: onRetake,
            child: const Text('Retake'),
          ),
          const SizedBox(height: 8),
          FButton(
            onPress: continueEnabled ? onContinue : null,
            child: const Text('Analyze anyway'),
          ),
        ],
      ),
    );
  }
}
