import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/circles.dart';
import '../domain/pebbles.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/loading_state.dart';

class CirclesPage extends ConsumerStatefulWidget {
  const CirclesPage({super.key});

  @override
  ConsumerState<CirclesPage> createState() => _CirclesPageState();
}

class _CirclesPageState extends ConsumerState<CirclesPage> {
  CircleView? _view;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final view = await ref.read(circleStoreProvider).load();
    if (!mounted) return;
    setState(() => _view = view);
  }

  Future<void> _cheer(String uid) async {
    final view = await ref.read(circleStoreProvider).cheer(uid);
    if (PebbleBook.cheerCounts(offline: view.offline)) {
      final at = DateTime.now().millisecondsSinceEpoch;
      await ref.read(dbProvider).unlockMilestone('circle_friend', at);
      PebbleSession.offer(const ['circle_friend']);
    }
    if (!mounted) return;
    setState(() {
      _view = view;
      _notice = view.notice.isEmpty ? null : view.notice;
    });
  }

  Future<void> _run(Future<CircleView> next) async {
    final view = await next;
    if (!mounted) return;
    setState(() {
      _view = view;
      _notice = view.notice.isEmpty ? null : view.notice;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.gentle;
    final view = _view;
    return FScaffold(
      header: FHeader.nested(
        title: const Text(CircleCopy.title),
        prefixes: [FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'), onPress: () => context.pop())],
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              physics: SnapScroll.physics,
              scrollCacheExtent: const ScrollCacheExtent.pixels(700),
              padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s4),
              children: [
                Text(CircleCopy.lead, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
                const SizedBox(height: 8),
                if (view == null) const SnapSkeleton(lines: 3) else ..._body(context, view, gentle),
                if (_notice != null) ...[
                  const SizedBox(height: 8),
                  Text(_notice!, key: const Key('circle-notice'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                ],
              ],
            ),
          ),
          if (view != null && view.ready)
            Padding(
              padding: const EdgeInsets.fromLTRB(SnapSpace.s4, 0, SnapSpace.s4, SnapSpace.s5),
              child: Column(
                children: [
                  SnapButton(label: CircleCopy.leave, onPress: () => _run(ref.read(circleStoreProvider).leave())),
                  const SizedBox(height: 8),
                  SnapButton(
                    label: CircleCopy.deleteData,
                    variant: .outline,
                    onPress: () => _run(ref.read(circleStoreProvider).deleteMyData()),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, CircleView view, bool gentle) {
    if (view.offline) {
      return [
        Text(CircleCopy.offline, style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
      ];
    }
    if (view.mode == 'empty') {
      return [
        Text(view.notice.isEmpty ? CircleCopy.empty : view.notice, style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
        const SizedBox(height: 12),
        SnapButton(
          key: const Key('circle-create'),
          label: CircleCopy.create,
          onPress: () => _run(ref.read(circleStoreProvider).create('A circle')),
        ),
      ];
    }
    return [
      Text(view.name, style: SnapType.body),
      const SizedBox(height: 4),
      Text(CircleCopy.membersLine(view.members.length, gentle: gentle), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
      if (!gentle && view.inviteCode.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(view.inviteCode, key: const Key('circle-code'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final share in [CircleShare.off, CircleShare.fasting, CircleShare.finished, CircleShare.both])
            PillButton(
              key: Key('circle-share-$share'),
              label: switch (share) {
                CircleShare.fasting => CircleCopy.fasting,
                CircleShare.finished => CircleCopy.finished,
                CircleShare.both => CircleCopy.shareBoth,
                _ => CircleCopy.shareOff,
              },
              selected: ref.watch(settingsProvider).circleShare == share,
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(circleShare: share)),
            ),
        ],
      ),
      const SizedBox(height: 12),
      for (final person in view.members) ...[
        HairlineCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(person.name, style: SnapType.body),
              const SizedBox(height: 4),
              Text(CircleCopy.statusLine(person.status), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
              if (person.uid != ref.read(circleStoreProvider).selfId) ...[
                const SizedBox(height: 8),
                SnapButton(
                  key: Key('circle-cheer-${person.uid}'),
                  label: gentle ? CircleCopy.cheerGentle : CircleCopy.cheer,
                  onPress: () => _cheer(person.uid),
                ),
                const SizedBox(height: 8),
                SnapButton(
                  key: Key('circle-block-${person.uid}'),
                  label: CircleCopy.block,
                  variant: .outline,
                  onPress: () => _run(ref.read(circleStoreProvider).block(person.uid)),
                ),
                const SizedBox(height: 8),
                SnapButton(
                  key: Key('circle-report-${person.uid}'),
                  label: CircleCopy.report,
                  variant: .outline,
                  onPress: () => _run(ref.read(circleStoreProvider).report(person.uid, CircleCopy.report)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    ];
  }
}
