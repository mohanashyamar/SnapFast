import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../domain/lessons.dart';
import '../domain/surface_copy.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import 'chrome.dart';

/// Shown once, before the first photo, description, voice estimate, or label scan.
class AiConsentCard extends StatelessWidget {
  const AiConsentCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s6),
      children: [
        Icon(FLucideIcons.cloud, size: SnapIcon.header, color: SnapPalette.of(context).fasting),
        const SizedBox(height: SnapSpace.s3),
        Text(SurfaceCopy.consentBody, style: SnapType.body.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s3),
        HairlineCard(
          padding: const EdgeInsets.all(SnapSpace.s3),
          child: Text(LessonBook.disclaimer, style: SnapType.caption.copyWith(color: colors.label)),
        ),
        const SizedBox(height: SnapSpace.s4),
        Semantics(
          button: true,
          label: SurfaceCopy.consentAgree,
          child: SnapButton(
            key: const Key('ai-consent-agree'),
            label: SurfaceCopy.consentAgree,
            onPress: () => Navigator.of(context).pop(true),
          ),
        ),
        const SizedBox(height: SnapSpace.s2),
        Semantics(
          button: true,
          label: SurfaceCopy.consentSkip,
          child: SnapButton(
            key: const Key('ai-consent-skip'),
            label: SurfaceCopy.consentSkip,
            variant: .outline,
            onPress: () => Navigator.of(context).pop(false),
          ),
        ),
      ],
    );
  }
}
