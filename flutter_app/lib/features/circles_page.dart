import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';

import '../debug_log.dart';
import '../domain/circles.dart';
import '../domain/pebbles.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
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
  String? _menu;
  String? _confirm;
  final _code = TextEditingController();
  final _email = TextEditingController();
  final _note = TextEditingController();
  var _phrase = 'here';
  var _reaction = '';

  @override
  void initState() {
    super.initState();
    _note.addListener(_onNote);
    _load();
  }

  @override
  void dispose() {
    _note.removeListener(_onNote);
    _code.dispose();
    _email.dispose();
    _note.dispose();
    super.dispose();
  }

  void _onNote() {
    if (mounted) setState(() {});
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
      await Clipboard.setData(ClipboardData(text: code));
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() => _notice = CircleCopy.codeCopied);
  }

  Future<void> _shareCode(String code) async {
    try {
      await SharePlus.instance.share(ShareParams(text: CircleCopy.inviteLine(code)));
    } catch (error) {
      debugNote('circle share', error);
    }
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

  void _closeOrPop() {
    if (_composer != null) {
      setState(() => _composer = null);
      return;
    }
    context.pop();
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
        prefixes: [FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'), onPress: _closeOrPop)],
      ),
      child: Column(
        children: [
          if (_notice != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, 0),
              child: Text(_notice!, key: const Key('circle-notice'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            ),
          if (view != null && !composing && view.offline)
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: SnapScroll.physics,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s6, SnapSpace.s4, SnapSpace.s6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: _body(context, view, gentle, hideCount),
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
          else
          Expanded(
            child: ListView(
              physics: SnapScroll.physics,
              scrollCacheExtent: const ScrollCacheExtent.pixels(900),
              padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s6),
              children: [
                if (view == null)
                  const SnapSkeleton(lines: 3)
                else if (composing)
                  ..._composerBody(context, view, gentle)
                else
                  ..._body(context, view, gentle, hideCount),
              ],
            ),
          ),
          if (composing)
            Padding(
              padding: const EdgeInsets.fromLTRB(SnapSpace.s4, 0, SnapSpace.s4, SnapSpace.s5),
              child: _PaletteButton(key: const Key('circle-note-send'), label: CircleCopy.send, onPress: () => _send(_composer!)),
            ),
        ],
      ),
    );
  }

  List<Widget> _body(BuildContext context, CircleView view, bool gentle, bool hideCount) {
    final colors = SnapColors.of(context);
    if (view.offline) {
      return [
        const _CircleSketch(offline: true),
        const SizedBox(height: SnapSpace.s4),
        Text(view.notice.isEmpty ? CircleCopy.offline : view.notice, key: const Key('circle-offline'), style: SnapType.body.copyWith(color: colors.label)),
      ];
    }
    if (view.mode == 'empty') {
      return [
        const _CircleSketch(offline: false),
        const SizedBox(height: SnapSpace.s3),
        Text(CircleCopy.empty, style: SnapType.body.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s4),
        _PaletteButton(
          key: const Key('circle-create'),
          label: CircleCopy.create,
          soft: true,
          onPress: () => _run(ref.read(circleStoreProvider).create('A circle')),
        ),
        const SizedBox(height: SnapSpace.s6),
        Text('Have a code already?', style: SnapType.caption.copyWith(color: colors.label)),
        const SizedBox(height: SnapSpace.s3),
        FTextField(key: const Key('circle-code-field'), control: .managed(controller: _code), label: const Text(CircleCopy.joinHint)),
        const SizedBox(height: SnapSpace.s2),
        _PaletteButton(
          key: const Key('circle-join'),
          label: CircleCopy.join,
          filled: false,
          onPress: () => _run(ref.read(circleStoreProvider).join(_code.text.trim())),
        ),
        const SizedBox(height: SnapSpace.s4),
        FTextField(key: const Key('circle-email'), control: .managed(controller: _email), label: const Text('Their email'), keyboardType: TextInputType.emailAddress),
        const SizedBox(height: SnapSpace.s2),
        _PaletteButton(
          key: const Key('circle-link'),
          label: CircleCopy.link,
          filled: false,
          onPress: () => _run(ref.read(circleStoreProvider).sendLink(_email.text.trim())),
        ),
      ];
    }
    final self = ref.read(circleStoreProvider).selfId;
    final incoming = [for (final cheer in view.cheers) if (cheer.toUid == self) cheer];
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      _Hero(name: view.name, people: view.members, hideCount: hideCount),
      if (incoming.isNotEmpty) ...[
        const SizedBox(height: SnapSpace.s6),
        Text(CircleCopy.words, style: SnapType.sectionTitle.copyWith(color: colors.text)),
        const SizedBox(height: SnapSpace.s3),
        for (var i = 0; i < incoming.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: SnapSpace.s2),
            child: _Arrive(
              index: i,
              child: _CheerCard(
                name: _who(view, incoming[i].fromUid),
                line: CheerText.line(incoming[i]),
                note: incoming[i].note,
                when: CircleCopy.ago(incoming[i].atMs, now, gentle: gentle),
              ),
            ),
          ),
      ],
      if (!gentle && view.inviteCode.isNotEmpty) ...[
        const SizedBox(height: SnapSpace.s6),
        _InviteCard(code: view.inviteCode, onCopy: () => _copy(view.inviteCode), onShare: () => _shareCode(view.inviteCode)),
      ],
      const SizedBox(height: SnapSpace.s6),
      Text(CircleCopy.shareLead, style: SnapType.body.copyWith(color: colors.text)),
      const SizedBox(height: SnapSpace.s2),
      _StatusBar(
        selected: ref.watch(settingsProvider).circleShare,
        onSelect: _share,
      ),
      const SizedBox(height: SnapSpace.s6),
      for (final person in view.members) ...[
        _MemberCard(
          person: person,
          self: person.uid == self,
          gentle: gentle,
          menu: _menu == person.uid,
          confirm: _confirm != null && _menu == person.uid ? _confirm : null,
          onCheer: () => _cheer(person.uid),
          onCompose: () => setState(() {
            _composer = person.uid;
            _phrase = 'here';
            _reaction = '';
            _menu = null;
            _confirm = null;
          }),
          onMenu: () => setState(() {
            _menu = _menu == person.uid ? null : person.uid;
            _confirm = null;
          }),
          onAsk: (kind) => setState(() => _confirm = kind),
          onCancel: () => setState(() => _confirm = null),
          onBlock: () {
            setState(() {
              _menu = null;
              _confirm = null;
            });
            _run(ref.read(circleStoreProvider).block(person.uid));
          },
          onReport: () {
            setState(() {
              _menu = null;
              _confirm = null;
            });
            _run(ref.read(circleStoreProvider).report(person.uid, CircleCopy.report));
          },
        ),
        const SizedBox(height: SnapSpace.s2),
      ],
      const SizedBox(height: SnapSpace.s4),
      _PaletteButton(label: CircleCopy.leave, filled: false, onPress: () => _run(ref.read(circleStoreProvider).leave())),
      const SizedBox(height: SnapSpace.s2),
      _PaletteButton(label: CircleCopy.deleteData, filled: false, onPress: () => _run(ref.read(circleStoreProvider).deleteMyData())),
    ];
  }

  List<Widget> _composerBody(BuildContext context, CircleView view, bool gentle) {
    final colors = SnapColors.of(context);
    CirclePerson? person;
    for (final member in view.members) {
      if (member.uid == _composer) person = member;
    }
    final count = _note.text.length;
    return [
      Row(
        children: [
          _Avatar(name: person?.name ?? 'A', index: 1),
          const SizedBox(width: SnapSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person?.name ?? CircleCopy.cheerGentle, style: SnapType.sectionTitle.copyWith(color: colors.text)),
                Text(CircleCopy.cheerGentle, style: SnapType.caption.copyWith(color: colors.label)),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: SnapSpace.s4),
      Wrap(
        spacing: SnapSpace.s2,
        runSpacing: SnapSpace.s2,
        children: [
          for (final entry in CheerText.phrases.entries)
            _ChoiceChip(
              key: Key('circle-phrase-${entry.key}'),
              label: entry.value,
              selected: _phrase == entry.key,
              onPress: () => setState(() => _phrase = entry.key),
            ),
        ],
      ),
      const SizedBox(height: SnapSpace.s3),
      Wrap(
        spacing: SnapSpace.s2,
        runSpacing: SnapSpace.s2,
        children: [
          for (final entry in CheerText.reactions.entries)
            _ChoiceChip(
              key: Key('circle-reaction-${entry.key}'),
              label: entry.value,
              selected: _reaction == entry.key,
              onPress: () => setState(() => _reaction = _reaction == entry.key ? '' : entry.key),
            ),
        ],
      ),
      const SizedBox(height: SnapSpace.s4),
      FTextField(key: const Key('circle-note'), control: .managed(controller: _note), label: const Text(CircleCopy.note), maxLines: 3),
      if (!gentle) ...[
        const SizedBox(height: SnapSpace.s1),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '$count/${CheerText.maxNote}',
            style: SnapType.figures(SnapType.caption.copyWith(color: count > CheerText.maxNote ? SnapTokens.pause : colors.label)),
          ),
        ),
      ],
    ];
  }

  String _who(CircleView view, String uid) {
    for (final person in view.members) {
      if (person.uid == uid) return person.name;
    }
    return 'A member';
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.name, required this.people, required this.hideCount});

  final String name;
  final List<CirclePerson> people;
  final bool hideCount;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SnapRadius.card),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.fasting.withValues(alpha: colors.dark ? 0.46 : 0.36),
            palette.meal.withValues(alpha: colors.dark ? 0.22 : 0.16),
          ],
        ),
        boxShadow: [BoxShadow(color: colors.lift, blurRadius: 28)],
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnapSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: SnapType.stageTitle.copyWith(color: colors.text)),
            const SizedBox(height: SnapSpace.s1),
            Text(CircleCopy.lead, style: SnapType.body.copyWith(color: colors.label)),
            const SizedBox(height: SnapSpace.s4),
            _AvatarStack(people: people),
            const SizedBox(height: SnapSpace.s2),
            Text(CircleCopy.membersLine(people.length, gentle: hideCount), style: SnapType.caption.copyWith(color: colors.label)),
          ],
        ),
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({required this.code, required this.onCopy, required this.onShare});

  final String code;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return HairlineCard(
      soft: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(CircleCopy.inviteTitle, style: SnapType.sectionTitle.copyWith(color: colors.text)),
          const SizedBox(height: SnapSpace.s3),
          Semantics(
            button: true,
            label: CircleCopy.copyCode,
            child: GestureDetector(
              onTap: onCopy,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.recess,
                  borderRadius: BorderRadius.circular(SnapRadius.pill),
                  border: Border.all(color: palette.fasting.withValues(alpha: 0.45)),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s2),
                    child: Row(
                      children: [
                        Icon(FLucideIcons.copy, size: SnapIcon.row, color: palette.fasting),
                        const SizedBox(width: SnapSpace.s2),
                        Expanded(
                          child: Text(
                            code,
                            key: const Key('circle-code'),
                            maxLines: 2,
                            style: SnapType.caption.copyWith(
                              fontFamily: 'monospace',
                              fontFamilyFallback: SnapType.fallback,
                              color: colors.text,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: SnapSpace.s4),
          Center(child: _QrMark(data: code)),
          const SizedBox(height: SnapSpace.s4),
          _PaletteButton(key: const Key('circle-share-sheet'), label: CircleCopy.shareCode, filled: false, onPress: onShare),
        ],
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    const shares = [CircleShare.off, CircleShare.fasting, CircleShare.finished, CircleShare.both];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.sheet,
        borderRadius: BorderRadius.circular(SnapRadius.recess),
        border: Border.all(color: colors.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final share in shares)
            Expanded(
              child: _Segment(
                key: Key('circle-share-$share'),
                label: CircleCopy.shareLabel(share),
                selected: selected == share,
                onPress: () => onSelect(share),
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({super.key, required this.label, required this.selected, required this.onPress});

  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPress,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: AnimatedContainer(
            duration: SnapMotion.span(context, SnapMotion.short),
            margin: const EdgeInsets.all(SnapSpace.s1),
            padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s1, vertical: SnapSpace.s2),
            decoration: BoxDecoration(
              color: selected ? palette.fasting : const Color(0x00000000),
              borderRadius: BorderRadius.circular(SnapRadius.recess - 4),
            ),
            child: Center(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: SnapType.caption.copyWith(color: selected ? palette.ink : colors.text, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.person,
    required this.self,
    required this.gentle,
    required this.menu,
    required this.confirm,
    required this.onCheer,
    required this.onCompose,
    required this.onMenu,
    required this.onAsk,
    required this.onCancel,
    required this.onBlock,
    required this.onReport,
  });

  final CirclePerson person;
  final bool self;
  final bool gentle;
  final bool menu;
  final String? confirm;
  final VoidCallback onCheer;
  final VoidCallback onCompose;
  final VoidCallback onMenu;
  final ValueChanged<String> onAsk;
  final VoidCallback onCancel;
  final VoidCallback onBlock;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return HairlineCard(
      soft: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Avatar(name: person.name, index: person.uid.hashCode),
              const SizedBox(width: SnapSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(person.name, style: SnapType.body.copyWith(color: colors.text, fontWeight: FontWeight.w600)),
                    const SizedBox(height: SnapSpace.s1),
                    _StatusChip(label: CircleCopy.statusLine(person.status)),
                  ],
                ),
              ),
              if (!self)
                Semantics(
                  button: true,
                  label: CircleCopy.more,
                  child: GestureDetector(
                    key: Key('circle-more-${person.uid}'),
                    onTap: onMenu,
                    behavior: HitTestBehavior.opaque,
                    child: SizedBox(width: 48, height: 48, child: Icon(FLucideIcons.ellipsis, size: SnapIcon.header, color: colors.label)),
                  ),
                ),
            ],
          ),
          if (!self) ...[
            const SizedBox(height: SnapSpace.s3),
            _PaletteButton(
              key: Key('circle-cheer-${person.uid}'),
              label: gentle ? CircleCopy.cheerGentle : CircleCopy.cheer,
              onPress: onCheer,
            ),
            const SizedBox(height: SnapSpace.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                key: Key('circle-compose-${person.uid}'),
                onTap: onCompose,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: SnapSpace.s2),
                    child: Text(CircleCopy.note, style: SnapType.body.copyWith(color: palette.fasting, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
            if (menu && confirm == null) ...[
              const SizedBox(height: SnapSpace.s2),
              Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _MenuLine(key: Key('circle-block-${person.uid}'), label: CircleCopy.block, onPress: () => onAsk('block')),
                    const SizedBox(height: SnapSpace.s1),
                    _MenuLine(key: Key('circle-report-${person.uid}'), label: CircleCopy.report, onPress: () => onAsk('report')),
                  ],
                ),
              ),
            ],
            if (menu && confirm != null) ...[
              const SizedBox(height: SnapSpace.s2),
              Text(confirm == 'block' ? CircleCopy.confirmBlock : CircleCopy.confirmReport, style: SnapType.body.copyWith(color: colors.text)),
              const SizedBox(height: SnapSpace.s2),
              Align(
                alignment: Alignment.centerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _MenuLine(
                      key: Key(confirm == 'block' ? 'circle-block-yes-${person.uid}' : 'circle-report-yes-${person.uid}'),
                      label: confirm == 'block' ? CircleCopy.block : CircleCopy.report,
                      onPress: confirm == 'block' ? onBlock : onReport,
                    ),
                    const SizedBox(height: SnapSpace.s1),
                    _MenuLine(label: CircleCopy.keepHere, onPress: onCancel),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _CheerCard extends StatelessWidget {
  const _CheerCard({required this.name, required this.line, required this.note, required this.when});

  final String name;
  final String line;
  final String note;
  final String? when;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return HairlineCard(
      soft: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Avatar(name: name, index: name.hashCode),
          const SizedBox(width: SnapSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(name, style: SnapType.body.copyWith(color: colors.text, fontWeight: FontWeight.w600))),
                    if (when != null) Text(when!, style: SnapType.caption.copyWith(color: colors.label)),
                  ],
                ),
                const SizedBox(height: SnapSpace.s1),
                Text(line, style: SnapType.body.copyWith(color: colors.text)),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: SnapSpace.s1),
                  Text(note, style: SnapType.caption.copyWith(color: colors.label)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.fasting.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(SnapRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s2, vertical: SnapSpace.s1),
        child: Text(label, style: SnapType.caption.copyWith(color: colors.text)),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({super.key, required this.label, required this.selected, required this.onPress});

  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    final room = MediaQuery.sizeOf(context).width - SnapSpace.s8 * 2;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPress,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: 48, maxWidth: room),
          child: AnimatedContainer(
            duration: SnapMotion.span(context, SnapMotion.short),
            padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s3, vertical: SnapSpace.s2),
            decoration: BoxDecoration(
              color: selected ? palette.fasting : colors.sheet,
              borderRadius: BorderRadius.circular(SnapRadius.pill),
              border: Border.all(color: selected ? palette.fasting : colors.hairline),
            ),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: SnapSpace.s1,
              children: [
                if (selected) Icon(FLucideIcons.check, size: SnapIcon.row, color: palette.ink),
                Text(label, style: SnapType.caption.copyWith(color: selected ? palette.ink : colors.text, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuLine extends StatelessWidget {
  const _MenuLine({super.key, required this.label, required this.onPress});

  final String label;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPress,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.sheet,
              borderRadius: BorderRadius.circular(SnapRadius.pill),
              border: Border.all(color: palette.fasting.withValues(alpha: 0.4)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4),
              child: Center(child: Text(label, style: SnapType.body.copyWith(color: colors.text, fontWeight: FontWeight.w600))),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaletteButton extends StatelessWidget {
  const _PaletteButton({super.key, required this.label, required this.onPress, this.filled = true, this.soft = false});

  final String label;
  final VoidCallback? onPress;
  final bool filled;

  /// Create uses the soft SnapColors lift, with no offset ledge. Other filled actions keep the palette glow.
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final colors = SnapColors.of(context);
    final button = Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPress,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: filled
                  ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [palette.fasting, Color.lerp(palette.fasting, palette.meal, 0.55)!])
                  : null,
              color: filled ? null : colors.card,
              borderRadius: BorderRadius.circular(SnapRadius.pill),
              border: filled ? null : Border.all(color: palette.fasting.withValues(alpha: 0.55)),
              boxShadow: !filled
                  ? null
                  : soft
                      ? [BoxShadow(color: colors.lift, blurRadius: 24)]
                      : [BoxShadow(color: palette.fasting.withValues(alpha: 0.38), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s3),
              child: Center(child: Text(label, textAlign: TextAlign.center, style: SnapType.body.copyWith(color: filled ? palette.ink : colors.text, fontWeight: FontWeight.w600))),
            ),
          ),
        ),
      ),
    );
    if (!filled) return button;
    return SnapPress(enabled: onPress != null, child: button);
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.index});

  final String name;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final tint = index.isEven ? palette.fasting : palette.meal;
    final letter = name.trim().isEmpty ? 'A' : name.trim()[0].toUpperCase();
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: tint,
        boxShadow: [BoxShadow(color: tint.withValues(alpha: 0.35), blurRadius: 10)],
      ),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(child: Text(letter, style: SnapType.body.copyWith(color: palette.ink, fontWeight: FontWeight.w600))),
      ),
    );
  }
}

class _AvatarStack extends StatelessWidget {
  const _AvatarStack({required this.people});

  final List<CirclePerson> people;

  @override
  Widget build(BuildContext context) {
    final shown = people.take(6).toList();
    const size = 40.0;
    const step = 26.0;
    return SizedBox(
      height: size,
      width: size + (shown.length - 1) * step,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(left: i * step, child: _Avatar(name: shown[i].name, index: i)),
        ],
      ),
    );
  }
}

class _QrMark extends StatelessWidget {
  const _QrMark({required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final image = QrImage(QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M));
    final paper = colors.dark ? palette.fasting : colors.card;
    final ink = colors.dark ? palette.ink : palette.fasting;
    return Semantics(
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.circular(SnapRadius.recess),
          boxShadow: [BoxShadow(color: palette.fasting.withValues(alpha: 0.3), blurRadius: 16)],
        ),
        child: Padding(
          padding: const EdgeInsets.all(SnapSpace.s3),
          child: CustomPaint(size: const Size(148, 148), painter: _QrPainter(image, ink: ink, paper: paper)),
        ),
      ),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.image, {required this.ink, required this.paper});

  final QrImage image;
  final Color ink;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final n = image.moduleCount;
    final cell = size.width / n;
    final quiet = Paint()..color = paper;
    canvas.drawRect(Offset.zero & size, quiet);
    final mark = Paint()..color = ink;
    for (var row = 0; row < n; row++) {
      for (var col = 0; col < n; col++) {
        if (!image.isDark(row, col)) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(col * cell, row * cell, cell, cell), const Radius.circular(0.6)),
          mark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.ink != ink || old.paper != paper || old.image.moduleCount != image.moduleCount;
}

class _CircleSketch extends StatelessWidget {
  const _CircleSketch({required this.offline});

  final bool offline;

  @override
  Widget build(BuildContext context) {
    final palette = SnapPalette.of(context);
    final color = offline ? SnapTokens.pause : palette.fasting;
    return Center(
      child: CustomPaint(
        size: const Size(168, 120),
        painter: _SketchPainter(color: color, glow: palette.meal.withValues(alpha: offline ? 0 : 0.45), offline: offline),
      ),
    );
  }
}

class _SketchPainter extends CustomPainter {
  _SketchPainter({required this.color, required this.glow, required this.offline});

  final Color color;
  final Color glow;
  final bool offline;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final left = Offset(size.width * 0.32, size.height * 0.5);
    final right = Offset(size.width * 0.68, size.height * 0.5);
    if (!offline) {
      canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.55), 46, Paint()..color = glow..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
    }
    canvas.drawCircle(left, 28, paint);
    canvas.drawCircle(right, 28, paint);
    if (offline) {
      final gap = Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(size.width * 0.42, size.height * 0.5), Offset(size.width * 0.5, size.height * 0.38), gap);
      canvas.drawLine(Offset(size.width * 0.5, size.height * 0.62), Offset(size.width * 0.58, size.height * 0.5), gap);
      return;
    }
    canvas.drawArc(Rect.fromCircle(center: Offset(size.width * 0.5, size.height * 0.62), radius: 18), 3.5, 2.4, false, paint);
  }

  @override
  bool shouldRepaint(_SketchPainter old) => old.color != color || old.offline != offline;
}

class _Arrive extends StatefulWidget {
  const _Arrive({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Arrive> createState() => _ArriveState();
}

class _ArriveState extends State<_Arrive> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: SnapMotion.span(context, SnapMotion.medium));
    if (_controller.duration == Duration.zero) {
      _controller.value = 1;
      return;
    }
    final delay = Duration(milliseconds: 50 * widget.index);
    Future<void>.delayed(delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = SnapMotion.enter.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * 12), child: child),
        );
      },
      child: widget.child,
    );
  }
}
