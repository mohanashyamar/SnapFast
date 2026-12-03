import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/enhanced_buttons.dart';
import '../widgets/loading_state.dart';

/// Loading state during food analysis
class SnapAnalyzingState extends StatelessWidget {
  const SnapAnalyzingState({super.key});

  @override
  Widget build(BuildContext context) {
    return const SnapLoading(
      message: 'Analyzing your meal...',
      showSpinner: true,
    );
  }
}

/// Error state with retry for vision/barcode failures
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
    return SnapErrorCard(
      message: message,
      actionLabel: 'Retry',
      onAction: onRetry,
      child: onUseBarcode != null
          ? Padding(
              padding: const EdgeInsets.only(top: 12),
              child: EnhancedActionButton(
                label: 'Try barcode scanner',
                onPress: onUseBarcode,
                variant: .outline,
              ),
            )
          : null,
    );
  }
}

/// Photo quality warning overlay
class PhotoQualityWarning extends StatelessWidget {
  const PhotoQualityWarning({
    super.key,
    required this.issue,
    required this.onRetake,
    required this.onContinue,
  });

  final String issue;
  final VoidCallback onRetake;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SnapColors.of(context).wash,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SnapTokens.error),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                IconData(0xe002, fontFamily: 'MaterialIcons'),
                size: 20,
                color: SnapTokens.error,
              ),
              const SizedBox(width: 8),
              const Text('Photo quality issue', style: SnapType.body),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            issue,
            style: SnapType.caption.copyWith(
              color: SnapColors.of(context).label,
            ),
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
                  onPress: onContinue,
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Camera/gallery source picker
class SnapSourcePicker extends StatelessWidget {
  const SnapSourcePicker({
    super.key,
    required this.onCamera,
    required this.onGallery,
    required this.onBarcode,
  });

  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onBarcode;

  @override
  Widget build(BuildContext context) {
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const MicroLabel('Choose source'),
          const SizedBox(height: 12),
          _SourceOption(
            icon: const IconData(0xe3af, fontFamily: 'MaterialIcons'),
            label: 'Take photo',
            description: 'Snap your meal now',
            onTap: onCamera,
          ),
          const SizedBox(height: 8),
          _SourceOption(
            icon: const IconData(0xe1a6, fontFamily: 'MaterialIcons'),
            label: 'Choose from gallery',
            description: 'Pick an existing photo',
            onTap: onGallery,
          ),
          const SizedBox(height: 8),
          _SourceOption(
            icon: const IconData(0xe429, fontFamily: 'MaterialIcons'),
            label: 'Scan barcode',
            description: 'Look up packaged food',
            onTap: onBarcode,
          ),
        ],
      ),
    );
  }
}

class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.icon,
    required this.label,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TapTarget(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: SnapColors.of(context).recess,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: SnapType.body),
                  Text(
                    description,
                    style: SnapType.caption.copyWith(
                      color: SnapColors.of(context).label,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              const IconData(0xe5cc, fontFamily: 'MaterialIcons'),
              size: 20,
              color: SnapColors.of(context).label,
            ),
          ],
        ),
      ),
    );
  }
}
