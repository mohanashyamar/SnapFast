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
    final colors = SnapColors.of(context);
    return Container(
      key: const Key('photo-quality'),
      padding: const EdgeInsets.all(SnapSpace.s4),
      decoration: BoxDecoration(
        color: colors.sheet,
        borderRadius: BorderRadius.circular(SnapRadius.recess),
        border: Border.all(color: SnapTokens.notice),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Row(
            children: [
              Icon(SnapIcons.alertCircle, size: 20, color: SnapTokens.notice),
              SizedBox(width: SnapSpace.s2),
              Text('Photo check', style: SnapType.body),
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

class FoodGateNotice extends StatelessWidget {
  const FoodGateNotice({
    super.key,
    required this.onRetake,
    required this.onSend,
    required this.onType,
    this.sendEnabled = true,
  });

  final VoidCallback onRetake;
  final VoidCallback onSend;
  final VoidCallback onType;
  final bool sendEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Container(
      key: const Key('food-gate'),
      padding: const EdgeInsets.all(SnapSpace.s4),
      decoration: BoxDecoration(
        color: colors.sheet,
        borderRadius: BorderRadius.circular(SnapRadius.recess),
        border: Border.all(color: SnapTokens.notice),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('This may not be food', style: SnapType.body),
          const SizedBox(height: SnapSpace.s2),
          Text(
            'The photo looks flat and gray. Retake it, type the meal, or send it anyway.',
            style: SnapType.caption.copyWith(color: colors.label),
          ),
          const SizedBox(height: SnapSpace.s3),
          FButton(variant: .outline, onPress: onRetake, child: const Text('Retake')),
          const SizedBox(height: SnapSpace.s2),
          FButton(variant: .outline, onPress: onType, child: const Text('Type the meal')),
          const SizedBox(height: SnapSpace.s2),
          FButton(onPress: sendEnabled ? onSend : null, child: const Text('Send anyway')),
        ],
      ),
    );
  }
}
