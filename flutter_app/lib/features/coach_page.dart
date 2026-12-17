import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../data/coach_store.dart';
import '../data/db.dart';
import '../domain/coach.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/coach_bubble.dart';
import 'me_pages.dart';

class CoachPage extends ConsumerStatefulWidget {
  const CoachPage({super.key});

  @override
  ConsumerState<CoachPage> createState() => _CoachPageState();
}

class _CoachPageState extends ConsumerState<CoachPage> {
  late final TextEditingController _input;
  late final FocusNode _focus;
  List<CoachTurn> _turns = const [];
  var _sending = false;
  var _hasText = false;
  var _skippedConsent = false;
  String? _banner;

  @override
  void initState() {
    super.initState();
    _input = TextEditingController();
    _focus = FocusNode();
    _input.addListener(_onInput);
    _load();
  }

  @override
  void dispose() {
    _input.removeListener(_onInput);
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onInput() {
    final next = _input.text.trim().isNotEmpty;
    if (next == _hasText || !mounted) return;
    setState(() => _hasText = next);
  }

  Future<void> _load() async {
    final turns = await ref.read(coachStoreProvider).load();
    if (!mounted) return;
    setState(() {
      _turns = turns;
      _banner = null;
      _sending = false;
    });
  }

  Future<void> _save(List<CoachTurn> turns) async {
    final kept = turns.length > 40 ? turns.sublist(turns.length - 40) : turns;
    await ref.read(coachStoreProvider).save(kept);
    if (!mounted) return;
    setState(() {
      _turns = kept;
      _sending = false;
    });
  }

  Future<void> _clear() async {
    await ref.read(coachStoreProvider).save(const []);
    if (!mounted) return;
    setState(() {
      _turns = const [];
      _banner = null;
      _sending = false;
    });
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _sending) return;
    final settings = ref.read(settingsProvider);
    final safety = CoachSafety.kind(text);
    if (safety.isNotEmpty) {
      final now = DateTime.now().millisecondsSinceEpoch;
      await _save([
        ..._turns,
        CoachTurn(role: 'user', text: text, atMs: now),
        CoachTurn(role: 'support', text: CoachSafety.noteFor(safety), atMs: now + 1),
      ]);
      _input.clear();
      return;
    }
    final sent = _turns.where((turn) => turn.fromUser).map((turn) => turn.atMs);
    if (CoachBudget.reached(sent, DateTime.now())) {
      setState(() => _banner = settings.gentle ? CoachCopy.capGentle : CoachCopy.capStandard);
      return;
    }
    setState(() {
      _sending = true;
      _banner = null;
    });
    final contextNote = CoachContext.summary(
      consent: settings.coachConsent,
      gentle: settings.gentle,
      faith: settings.faith,
      fasting: settings.activeFastStartMs > 0,
      mealNames: _mealNames,
    );
    final result = await ref.read(coachGatewayProvider).ask(
          text: text,
          context: contextNote,
          gentle: settings.gentle,
          faith: settings.faith,
        );
    if (!mounted) return;
    if (result.status == 'offline') {
      setState(() {
        _sending = false;
        _banner = CoachCopy.offline;
      });
      return;
    }
    if (result.status == 'cap') {
      setState(() {
        _sending = false;
        _banner = settings.gentle ? CoachCopy.capGentle : CoachCopy.capStandard;
      });
      return;
    }
    if (result.status == 'rate') {
      setState(() {
        _sending = false;
        _banner = CoachCopy.rate;
      });
      return;
    }
    if (result.status == 'unavailable') {
      setState(() {
        _sending = false;
        _banner = CoachCopy.unavailable;
      });
      return;
    }
    if (result.status != 'ok') {
      setState(() {
        _sending = false;
        _banner = CoachCopy.error;
      });
      return;
    }
    final reply = result.support
        ? result.text
        : CoachReplyShape.apply(result.text, gentle: settings.gentle, faith: settings.faith);
    final now = DateTime.now().millisecondsSinceEpoch;
    await _save([
      ..._turns,
      CoachTurn(role: 'user', text: text, atMs: now),
      CoachTurn(role: result.support ? 'support' : 'coach', text: reply, atMs: now + 1),
    ]);
    _input.clear();
  }

  List<String> _mealNames = const [];

  List<String> _namesFor(List<MealRow> meals) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    return [for (final meal in meals) if (meal.timestamp >= start) meal.name];
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(coachStoreProvider, (previous, next) {
      if (!identical(previous, next)) _load();
    });
    final settings = ref.watch(settingsProvider);
    _mealNames = _namesFor(ref.watch(mealsProvider).asData?.value ?? const <MealRow>[]);
    if (!settings.premium) {
      return MePage(
        title: CoachCopy.title,
        children: [
          Text(CoachCopy.locked, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
          const SizedBox(height: SnapSpace.s4),
          CoachAction(key: const Key('coach-pro'), label: CoachCopy.seePro, onPress: () => context.go('/me/pro')),
        ],
      );
    }
    final showConsent = !settings.coachConsent && !_skippedConsent;
    return FScaffold(
      header: FHeader.nested(
        title: const Text(CoachCopy.title),
        prefixes: [
          FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'), onPress: () => context.pop()),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s3),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                physics: SnapScroll.physics,
                scrollCacheExtent: const ScrollCacheExtent.pixels(400),
                children: [
                  if (_banner != null) ...[
                    CoachBanner(text: _banner!),
                    const SizedBox(height: SnapSpace.s3),
                  ],
                  if (showConsent) ...[
                    HairlineCard(
                      padding: const EdgeInsets.all(SnapSpace.s3),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(CoachCopy.consentBody, style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
                          const SizedBox(height: SnapSpace.s3),
                          CoachAction(
                            key: const Key('coach-consent-yes'),
                            label: CoachCopy.consentYes,
                            onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(coachConsent: true)),
                          ),
                          const SizedBox(height: SnapSpace.s2),
                          CoachAction(
                            key: const Key('coach-consent-no'),
                            label: CoachCopy.consentNo,
                            filled: false,
                            onPress: () => setState(() => _skippedConsent = true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SnapSpace.s3),
                  ],
                  if (_turns.isEmpty) ...[
                    Text(CoachCopy.empty, style: SnapType.body.copyWith(color: SnapColors.of(context).label)),
                    const SizedBox(height: SnapSpace.s3),
                    for (var i = 0; i < CoachCopy.prompts.length; i++) ...[
                      CoachAction(
                        key: Key('coach-prompt-$i'),
                        label: CoachCopy.prompts[i],
                        filled: false,
                        onPress: _sending ? null : () => _send(CoachCopy.prompts[i]),
                      ),
                      const SizedBox(height: SnapSpace.s2),
                    ],
                  ] else ...[
                    for (final turn in _turns) ...[
                      CoachBubble(role: turn.role, text: turn.text),
                      const SizedBox(height: SnapSpace.s2),
                    ],
                    const SizedBox(height: SnapSpace.s2),
                    CoachAction(key: const Key('coach-clear'), label: CoachCopy.clear, filled: false, onPress: _clear),
                  ],
                ],
              ),
            ),
            if (_sending) ...[
              const SizedBox(height: SnapSpace.s2),
              const CoachTyping(),
            ],
            const SizedBox(height: SnapSpace.s2),
            CoachComposer(controller: _input, focusNode: _focus, onSend: _hasText && !_sending ? () => _send(_input.text) : null),
          ],
        ),
      ),
    );
  }
}
