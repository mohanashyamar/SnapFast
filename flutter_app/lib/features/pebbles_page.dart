import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../data/db.dart';
import '../domain/pebbles.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/pebble_badge.dart';

class PebblesPage extends ConsumerWidget {
  const PebblesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final calm = settings.hideScores;
    final earned = {for (final row in ref.watch(milestoneProvider).value ?? const <Milestone>[]) row.id};
    final colors = SnapColors.of(context);
    final lead = settings.faith
        ? 'These stay quiet. None of them mark a holy day.'
        : (calm ? 'Quiet stones. They stay.' : 'They stay. A quiet day does not take one back.');
    return FScaffold(
      header: const FHeader(title: Text('Pebbles')),
      child: ListView(
        physics: SnapScroll.physics,
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: [
          Text(lead, style: SnapType.body.copyWith(color: colors.text)),
          const SizedBox(height: SnapSpace.s2),
          Text(
            earned.isEmpty ? 'Pebbles wait here. They stay once earned.' : (calm ? 'A few are yours.' : '${earned.where((id) => PebbleBook.byId(id) != null).length} of ${PebbleBook.all.length}'),
            key: const Key('pebble-count'),
            style: calm ? SnapType.caption.copyWith(color: colors.label) : SnapType.figures(SnapType.sectionTitle.copyWith(color: colors.text)),
          ),
          const SizedBox(height: SnapSpace.s4),
          BadgeShelf(earned: earned, calm: calm, haptics: settings.haptics),
        ],
      ),
    );
  }
}
