import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../domain/circles.dart';
import '../domain/pebbles.dart';
import '../state/providers.dart';
import '../theme/snap_motion.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/loading_state.dart';

class CirclesPage extends ConsumerStatefulWidget {
  const CirclesPage({super.key, this.openCheerFor});

  /// Opens the cheer composer once the circle has loaded. Screens and tests use this.
  final String? openCheerFor;

  @override
  ConsumerState<CirclesPage> createState() => _CirclesPageState();
}

class _CirclesPageState extends ConsumerState<CirclesPage> {
  CircleView? _view;
  String? _notice;
  String? _composer;
  final _code = TextEditingController();
  final _email = TextEditingController();
  final _note = TextEditingController();
  var _phrase = 'here';
  var _reaction = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
    _email.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final view = await ref.read(circleStoreProvider).load();
    await _after(view);
    final open = widget.openCheerFor;
    if (!mounted || open == null) return;
    if (_view?.members.any((person) => person.uid == open) ?? false) {
      setState(() => _composer = open);
    }
  }

  Future<void> _cheer(String uid, {String phrase = 'here', String reaction = '', String note = ''}) async {
    final view = await ref.read(circleStoreProvider).cheer(uid, phrase: phrase, reaction: reaction, note: note);
    await _after(view);
  }

  Future<void> _share(String share) async {
    await ref.read(settingsProvider.notifier).patch((settings) => settings.copyWith(circleShare: share));
    final settings = ref.read(settingsProvider);
    final fasting = settings.activeFastStartMs > 0;
    final view = await ref.read(circleStoreProvider).publish(
      CirclePulse.publish(share: share, status: fasting ? CircleStatus.fasting : CircleStatus.finished),
    );
    await _after(view);
  }

  Future<void> _send(String uid) async {
    final raw = _note.text;
    if (raw.trim().length > CheerText.maxNote) {
      setState(() => _notice = CircleCopy.shorter);
      return;
    }
    if (CheerText.note(raw) == null) {
      setState(() => _notice = CircleCopy.kinder);
      return;
    }
    await _cheer(uid, phrase: _phrase, reaction: _reaction, note: raw);
    if (!mounted || _view?.delivered != true) return;
    setState(() => _composer = null);
    _note.clear();
  }

  Future<void> _copy(String code) async {
    try {
      await Clipboard.setData(ClipboardData(text: CircleCopy.inviteLine(code)));
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() => _notice = CircleCopy.codeCopied);
  }

  Future<void> _run(Future<CircleView> next) async {
    await _after(await next);
  }

  Future<void> _after(CircleView view) async {
    if (view.delivered && !view.offline && !ref.read(settingsProvider).faith && PebbleBook.cheerCounts(offline: view.offline, pending: false)) {
      await ref.read(dbProvider).unlockMilestone('circle_friend', DateTime.now().millisecondsSinceEpoch);
      PebbleSession.offer(const ['circle_friend']);
    }
    if (!mounted) return;
    setState(() {
      if (view.offline && _view != null && _view!.ready) {
        _notice = view.notice.isEmpty ? CircleCopy.unreachable : view.notice;
        return;
      }
      _view = view;
      _notice = _banner(view);
    });
  }

  String? _banner(CircleView view) {
    if (view.notice.isEmpty) return null;
    if (view.offline && view.notice == CircleCopy.offline) return null;
    if (view.mode == 'empty' && view.notice == CircleCopy.empty) return null;
    return view.notice;
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final gentle = settings.gentle;
    final hideCount = settings.gentle || settings.faith;
    final view = _view;
    final composing = _composer != null && view != null && view.ready;
    return FScaffold(
      header: FHeader.nested(
        title: const Text(CircleCopy.title),
        prefixes: [FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header), onPress: () => context.pop())],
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
                const SizedBox(height: SnapSpace.s2),
                if (_notice != null) ...[
                  Text(_notice!, key: const Key('circle-notice'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
                  const SizedBox(height: SnapSpace.s2),
                ],
                if (view == null)
                  const SnapSkeleton(lines: 3)
                else if (composing)
                  ..._composerBody(context, view, hideCount)
                else
                  ..._body(context, view, gentle, hideCount),
              ],
            ),
          ),
          if (composing)
            Padding(
              padding: const EdgeInsets.fromLTRB(SnapSpace.s4, 0, SnapSpace.s4, SnapSpace.s5),
              child: _CircleButton(key: const Key('circle-note-send'), label: CircleCopy.send, onPress: () => _send(_composer!)),
            ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, CircleView view, bool gentle, bool hideCount) {
    final colors = SnapColors.of(context);
    if (view.offline) {
      return [
        Text(view.notice.isEmpty ? CircleCopy.offline : view.notice, key: const Key('circle-offline'), style: SnapType.body.copyWith(color: colors.label)),
      ];
    }
    if (view.mode == 'empty') {
      return [
        Text(CircleCopy.empty, style: SnapType.body.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s3),
        _CircleButton(
          key: const Key('circle-create'),
          label: CircleCopy.create,
          onPress: () => _run(ref.read(circleStoreProvider).create('A circle')),
        ),
        const SizedBox(height: SnapSpace.s4),
        FTextField(key: const Key('circle-code-field'), control: .managed(controller: _code), label: const Text(CircleCopy.joinHint)),
        const SizedBox(height: SnapSpace.s2),
        _CircleButton(
          key: const Key('circle-join'),
          label: CircleCopy.join,
          variant: .outline,
          onPress: () => _run(ref.read(circleStoreProvider).join(_code.text.trim())),
        ),
        const SizedBox(height: SnapSpace.s4),
        FTextField(key: const Key('circle-email'), control: .managed(controller: _email), label: const Text('Email'), keyboardType: TextInputType.emailAddress),
        const SizedBox(height: SnapSpace.s2),
        _CircleButton(
          key: const Key('circle-link'),
          label: CircleCopy.link,
          variant: .outline,
          onPress: () => _run(ref.read(circleStoreProvider).sendLink(_email.text.trim())),
        ),
      ];
    }
    final incoming = [for (final cheer in view.cheers) if (cheer.toUid == ref.read(circleStoreProvider).selfId) cheer];
    return [
      Text(view.name, style: SnapType.sectionTitle.copyWith(color: colors.text)),
      const SizedBox(height: SnapSpace.s1),
      Text(CircleCopy.membersLine(view.members.length, gentle: hideCount), style: SnapType.caption.copyWith(color: colors.label)),
      if (incoming.isNotEmpty) ...[
        const SizedBox(height: SnapSpace.s4),
        Text(CircleCopy.words, style: SnapType.sectionTitle.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s2),
        for (final cheer in incoming) ...[
          Text('${_who(view, cheer.fromUid)} · ${CheerText.line(cheer)}', style: SnapType.body.copyWith(color: colors.text)),
          if (cheer.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: SnapSpace.s1),
              child: Text(cheer.note, style: SnapType.caption.copyWith(color: colors.label)),
            ),
          const SizedBox(height: SnapSpace.s2),
        ],
      ],
      if (!gentle && view.inviteCode.isNotEmpty) ...[
        const SizedBox(height: SnapSpace.s2),
        Text(view.inviteCode, key: const Key('circle-code'), style: SnapType.caption.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s1),
        Text(CircleCopy.inviteLine(view.inviteCode), style: SnapType.caption.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s2),
        _CircleButton(key: const Key('circle-copy'), label: CircleCopy.copyCode, variant: .outline, onPress: () => _copy(view.inviteCode)),
      ],
      const SizedBox(height: SnapSpace.s4),
      Text(CircleCopy.shareLead, style: SnapType.body.copyWith(color: colors.text)),
      const SizedBox(height: SnapSpace.s2),
      Wrap(
        spacing: SnapSpace.s2,
        runSpacing: SnapSpace.s2,
        children: [
          for (final share in [CircleShare.off, CircleShare.fasting, CircleShare.finished, CircleShare.both])
            PillButton(
              key: Key('circle-share-$share'),
              label: CircleCopy.shareLabel(share),
              selected: ref.watch(settingsProvider).circleShare == share,
              onPress: () => _share(share),
            ),
        ],
      ),
      const SizedBox(height: SnapSpace.s4),
      for (final person in view.members) ...[
        HairlineCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(person.name, style: SnapType.body.copyWith(color: colors.text)),
              const SizedBox(height: SnapSpace.s1),
              Text(CircleCopy.statusLine(person.status), style: SnapType.caption.copyWith(color: colors.label)),
              if (person.uid != ref.read(circleStoreProvider).selfId) ...[
                const SizedBox(height: SnapSpace.s2),
                _CircleButton(
                  key: Key('circle-cheer-${person.uid}'),
                  label: gentle ? CircleCopy.cheerGentle : CircleCopy.cheer,
                  onPress: () => _cheer(person.uid),
                ),
                const SizedBox(height: SnapSpace.s2),
                _CircleButton(
                  key: Key('circle-compose-${person.uid}'),
                  label: CircleCopy.note,
                  variant: .outline,
                  onPress: () => setState(() {
                    _composer = person.uid;
                    _phrase = 'here';
                    _reaction = '';
                  }),
                ),
                const SizedBox(height: SnapSpace.s2),
                _CircleButton(
                  key: Key('circle-block-${person.uid}'),
                  label: CircleCopy.block,
                  variant: .outline,
                  onPress: () => _run(ref.read(circleStoreProvider).block(person.uid)),
                ),
                const SizedBox(height: SnapSpace.s2),
                _CircleButton(
                  key: Key('circle-report-${person.uid}'),
                  label: CircleCopy.report,
                  variant: .outline,
                  onPress: () => _run(ref.read(circleStoreProvider).report(person.uid, CircleCopy.report)),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: SnapSpace.s2),
      ],
      const SizedBox(height: SnapSpace.s4),
      _CircleButton(label: CircleCopy.leave, onPress: () => _run(ref.read(circleStoreProvider).leave())),
      const SizedBox(height: SnapSpace.s2),
      _CircleButton(
        label: CircleCopy.deleteData,
        variant: .outline,
        onPress: () => _run(ref.read(circleStoreProvider).deleteMyData()),
      ),
    ];
  }

  List<Widget> _composerBody(BuildContext context, CircleView view, bool hideCount) {
    final colors = SnapColors.of(context);
    CirclePerson? person;
    for (final member in view.members) {
      if (member.uid == _composer) person = member;
    }
    return [
      _CircleButton(label: CircleCopy.back, variant: .outline, onPress: () => setState(() => _composer = null)),
      const SizedBox(height: SnapSpace.s4),
      Text(person?.name ?? CircleCopy.cheerGentle, style: SnapType.sectionTitle.copyWith(color: colors.text)),
      const SizedBox(height: SnapSpace.s1),
      Text(CircleCopy.cheerGentle, style: SnapType.caption.copyWith(color: colors.label)),
      const SizedBox(height: SnapSpace.s4),
      Wrap(
        spacing: SnapSpace.s2,
        runSpacing: SnapSpace.s2,
        children: [
          for (final entry in CheerText.phrases.entries)
            PillButton(
              key: Key('circle-phrase-${entry.key}'),
              label: entry.value,
              selected: _phrase == entry.key,
              onPress: () => setState(() => _phrase = entry.key),
            ),
        ],
      ),
      const SizedBox(height: SnapSpace.s4),
      Wrap(
        spacing: SnapSpace.s2,
        runSpacing: SnapSpace.s2,
        children: [
          for (final entry in CheerText.reactions.entries)
            PillButton(
              key: Key('circle-reaction-${entry.key}'),
              label: entry.value,
              selected: _reaction == entry.key,
              onPress: () => setState(() => _reaction = _reaction == entry.key ? '' : entry.key),
            ),
        ],
      ),
      const SizedBox(height: SnapSpace.s4),
      Text(hideCount ? CircleCopy.noteHint : CircleCopy.noteHintCount, style: SnapType.caption.copyWith(color: colors.label)),
      const SizedBox(height: SnapSpace.s2),
      FTextField(key: const Key('circle-note'), control: .managed(controller: _note), label: const Text(CircleCopy.note), maxLines: 3),
    ];
  }

  String _who(CircleView view, String uid) {
    for (final person in view.members) {
      if (person.uid == uid) return person.name;
    }
    return 'A member';
  }
}

/// Circle actions use the large Forui size so the target stays at least 48 dp.
class _CircleButton extends StatelessWidget {
  const _CircleButton({super.key, required this.label, required this.onPress, this.variant = .primary});

  final String label;
  final VoidCallback? onPress;
  final FButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final raw = constraints.maxWidth;
        var max = raw.isFinite ? raw - 36 : 320.0;
        if (max < 48) max = 48;
        final button = ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: FButton(
            size: .lg,
            variant: variant,
            onPress: onPress,
            child: ConstrainedBox(constraints: BoxConstraints(maxWidth: max), child: Text(label, textAlign: TextAlign.center)),
          ),
        );
        if (variant != .primary) return button;
        return SnapPress(enabled: onPress != null, child: button);
      },
    );
  }
}
