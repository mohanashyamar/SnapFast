import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/providers.dart';
import '../theme/tokens.dart';
import 'check_in_faces.dart';
import 'chrome.dart';

/// Optional one-tap note after a fast or a meal. Skip leaves nothing stored.
class CheckInBanner extends ConsumerWidget {
  const CheckInBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(checkInOfferProvider);
    if (kind == null) return const SizedBox.shrink();
    final line = kind == 'fast' ? 'How did the fast feel?' : 'How did that meal feel?';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: HairlineCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(line, style: SnapType.body),
            const SizedBox(height: 4),
            Text('Optional. It is not a score.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            CheckInFaces(
              onPick: (level) {
                unawaited(ref.read(dbProvider).insertCheckIn(DateTime.now().millisecondsSinceEpoch, kind, level).then((_) {
                  ref.read(checkInOfferProvider.notifier).clear();
                }));
              },
            ),
            TapTarget(
              onTap: () => ref.read(checkInOfferProvider.notifier).clear(),
              child: Text('Not now', style: SnapType.label.copyWith(color: SnapColors.of(context).label)),
            ),
          ],
        ),
      ),
    );
  }
}
