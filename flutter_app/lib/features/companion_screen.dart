import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/companion_sync.dart';
import '../data/db.dart';
import '../data/settings.dart';
import '../domain/companion.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/companion_mark.dart';

class CompanionScreen extends ConsumerStatefulWidget {
  const CompanionScreen({super.key});

  @override
  ConsumerState<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends ConsumerState<CompanionScreen> {
  late final TextEditingController _input;
  late final FocusNode _focus;
  var _busy = false;
  var _hasText = false;
  var _cloudBadge = false;
  String? _boundUid;

  @override
  void initState() {
    super.initState();
    _input = TextEditingController();
    _focus = FocusNode();
    _input.addListener(() {
      final next = _input.text.trim().isNotEmpty;
      if (next == _hasText || !mounted) return;
      setState(() => _hasText = next);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  CompanionFacts _facts(Settings settings, List<MealRow> meals, List<FastRow> fasts, List<WaterRow> water) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final todayMeals = [for (final meal in meals) if (DayKey.same(meal.timestamp, start)) meal.name];
    final waterMl = water.where((row) => DayKey.same(row.timestamp, start)).fold<int>(0, (sum, row) => sum + row.ml);
    final fasting = settings.activeFastStartMs > 0;
    final elapsed = fasting ? now.difference(DateTime.fromMillisecondsSinceEpoch(settings.activeFastStartMs)).inHours : 0;
    var shortFasts = 0;
    var brokeEarly = false;
    for (final fast in fasts) {
      final end = fast.endMs;
      if (end == null || end <= fast.startMs) continue;
      final hours = (end - fast.startMs) / 3600000;
      if (DayKey.same(end, start) && hours < fast.targetHours * 0.85) brokeEarly = true;
      if (fast.startMs >= DayKey.shift(start, -7).millisecondsSinceEpoch && hours < fast.targetHours * 0.75) {
        shortFasts += 1;
      }
    }
    final note = settings.reflection.split(';').where((row) => row.isNotEmpty).toList();
    var sleepShort = false;
    var moodLow = false;
    if (note.isNotEmpty) {
      final bits = note.last.split(':');
      if (bits.length >= 3) {
        sleepShort = int.tryParse(bits[1]) == 0;
        moodLow = int.tryParse(bits[2]) == 0;
      }
    }
    final veg = settings.foodPrefs.contains('vegetarian') || settings.foodPrefs.contains('vegan') || settings.foodPrefs.contains('jain');
    return CompanionFacts(
      fasting: fasting,
      elapsedHours: elapsed,
      protocolId: settings.protocolId,
      targetHours: Protocol.of(settings.protocolId).fastHours <= 0 ? settings.customFastHours : Protocol.of(settings.protocolId).fastHours,
      veg: veg,
      hour: now.hour,
      waterLow: now.hour >= 15 && waterMl < (settings.waterTarget * 0.4).round(),
      sleepShort: sleepShort,
      moodLow: moodLow,
      roughWeek: shortFasts >= 2,
      brokeEarly: brokeEarly && !fasting,
      gentle: settings.gentle,
      faith: settings.faith,
      age: settings.age ?? 0,
      pregnant: settings.pregnant,
      mealNames: todayMeals,
      fastLoggedToday: fasting || fasts.any((fast) => DayKey.same(fast.startMs, start) || (fast.endMs != null && DayKey.same(fast.endMs!, start))),
      waterLoggedToday: waterMl > 0,
    );
  }

  bool _maySend(String text, Settings settings) {
    if (CompanionGate.blocksCloud(text) || settings.pregnant) return false;
    final age = settings.age;
    return age == null || age <= 0 || age >= 18;
  }

  CompanionSyncPayload _payload(Settings settings) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final meals = ref.read(mealsProvider).asData?.value ?? const <MealRow>[];
    final fasts = ref.read(fastsProvider).asData?.value ?? const <FastRow>[];
    final water = ref.read(waterProvider).asData?.value ?? const <WaterRow>[];
    final veg = settings.foodPrefs.contains('vegetarian') || settings.foodPrefs.contains('vegan') || settings.foodPrefs.contains('jain');
    final reflections = <Map<String, Object?>>[];
    final note = settings.reflection.split(';').where((row) => row.isNotEmpty).toList();
    if (note.isNotEmpty) {
      final bits = note.last.split(':');
      if (bits.length >= 3) {
        final energy = int.tryParse(bits[1]);
        final mood = int.tryParse(bits[2]);
        if (energy != null && mood != null) {
          reflections.add({'atMs': start.millisecondsSinceEpoch, 'mood': mood.clamp(0, 2), 'energy': energy.clamp(0, 2)});
        }
      }
    }
    return CompanionSyncPayload(
      profile: CompanionProfile.map(
        gentle: settings.gentle,
        faith: settings.faith,
        veg: veg,
        pregnant: settings.pregnant,
        age: settings.age ?? 0,
        protocolId: settings.protocolId,
        dayStartMs: start.millisecondsSinceEpoch,
      ),
      plan: {'protocolId': settings.protocolId},
      meals: [
        for (final meal in meals.take(40))
          if (meal.name.trim().isNotEmpty) {'name': meal.name.trim().length > 80 ? meal.name.trim().substring(0, 80) : meal.name.trim(), 'timestamp': meal.timestamp},
      ],
      fasts: [
        for (final fast in fasts.take(40))
          if (fast.endMs != null)
            {'startMs': fast.startMs, 'endMs': fast.endMs, 'targetHours': fast.targetHours, 'protocolId': fast.protocolId},
      ],
      water: [
        for (final row in water.take(40)) {'timestamp': row.timestamp, 'ml': row.ml.clamp(0, 5000)},
      ],
      reflections: reflections,
    );
  }

  void _bind(String? uid) {
    if (_boundUid == uid) return;
    final session = ref.read(companionSessionProvider);
    final history = ref.read(companionHistoryProvider);
    session.switchTo(uid, clearLocal: (previous) => unawaited(history.clear(previous)));
    _boundUid = uid;
    _cloudBadge = false;
  }

  Future<void> _ask(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _busy) return;
    final settings = ref.read(settingsProvider);
    final pack = await ref.read(companionPackProvider.future);
    if (!mounted) return;
    setState(() => _busy = true);
    final uid = ref.read(companionAuthProvider);
    if (uid != null && settings.companionConsent && _maySend(text, settings)) {
      try {
        await ref.read(companionSyncProvider).push(uid, _payload(settings));
      } catch (_) {
        // The function still answers from whatever is already stored.
      }
    }
    final outcome = await CompanionCoordinator.ask(
      text: text,
      facts: _facts(
        settings,
        ref.read(mealsProvider).asData?.value ?? const <MealRow>[],
        ref.read(fastsProvider).asData?.value ?? const <FastRow>[],
        ref.read(waterProvider).asData?.value ?? const <WaterRow>[],
      ),
      pack: pack,
      signedIn: ref.read(companionAuthProvider) != null,
      consent: settings.companionConsent,
      cloud: ref.read(companionCloudProvider),
    );
    if (!mounted) return;
    final session = ref.read(companionSessionProvider);
    session.add(CompanionTurn(role: 'user', text: text, topic: 'log'));
    session.add(CompanionTurn(
      role: 'companion',
      text: outcome.reply.text,
      topic: outcome.reply.topic,
      suggestion: outcome.reply.suggestion,
      fromCloud: outcome.usedCloud,
    ));
    setState(() {
      _busy = false;
      _cloudBadge = outcome.usedCloud;
      _input.clear();
    });
  }

  Future<void> _confirm(String protocolId) async {
    final settings = ref.read(settingsProvider);
    final protocol = Protocol.of(protocolId);
    if (!FastingEngine.protocolAllowed(protocol, gentleSupport: settings.gentleSupport)) return;
    await ref.read(settingsProvider.notifier).patch((current) => current.copyWith(protocolId: protocolId));
    if (!mounted) return;
    ref.read(companionSessionProvider).add(const CompanionTurn(role: 'companion', text: CompanionCopy.saved, topic: 'fasting'));
    setState(() {});
  }

  Future<void> _confirmClear() async {
    final colors = SnapColors.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SnapRadius.card)),
        title: Text(CompanionCopy.clearAsk, style: SnapType.sectionTitle.copyWith(color: colors.text)),
        content: Text(CompanionCopy.clearHint, style: SnapType.body.copyWith(color: colors.text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(CompanionCopy.clearNo, style: TextStyle(color: colors.text)),
          ),
          TextButton(
            key: const Key('companion-clear-yes'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(CompanionCopy.clear, style: TextStyle(color: colors.text)),
          ),
        ],
      ),
    );
    if (yes == true) await _clear();
  }

  Future<void> _clear() async {
    final uid = ref.read(companionAuthProvider);
    ref.read(companionSessionProvider).clearTurns();
    await ref.read(companionHistoryProvider).clear(uid);
    if (!mounted) return;
    setState(() => _cloudBadge = false);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final uid = ref.watch(companionAuthProvider);
    _bind(uid);
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final facts = _facts(
      settings,
      ref.watch(mealsProvider).asData?.value ?? const <MealRow>[],
      ref.watch(fastsProvider).asData?.value ?? const <FastRow>[],
      ref.watch(waterProvider).asData?.value ?? const <WaterRow>[],
    );
    final session = ref.watch(companionSessionProvider);
    final badge = _cloudBadge ? CompanionCopy.privateBadge : CompanionCopy.offlineBadge;
    final signedOut = uid == null;
    final canClear = !signedOut && settings.companionConsent;
    return FScaffold(
      header: FHeader.nested(
        title: Text(CompanionCopy.title, style: SnapType.sectionTitle.copyWith(color: colors.text)),
        prefixes: [
          FHeaderAction(
            icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header, semanticLabel: 'Back'),
            onPress: () => context.pop(),
          ),
        ],
        suffixes: [
          if (canClear)
            FHeaderAction(
              key: const Key('companion-clear'),
              icon: const Icon(FLucideIcons.trash2, size: SnapIcon.header),
              semanticsLabel: CompanionCopy.clear,
              onPress: () {
                unawaited(_confirmClear());
              },
            ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s4),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                physics: SnapScroll.physics,
                children: [
                  _Hero(badge: badge),
                  if (facts.waterLow) ...[
                    const SizedBox(height: SnapSpace.s2),
                    Text(CompanionCopy.quietWater, key: const Key('companion-quiet'), style: SnapType.caption.copyWith(color: const Color(0xFF6B7785))),
                  ],
                  const SizedBox(height: SnapSpace.s4),
                  if (signedOut) ...[
                    Text(CompanionCopy.signIn, key: const Key('companion-signin'), style: SnapType.body.copyWith(color: colors.text)),
                    const SizedBox(height: SnapSpace.s3),
                  ] else if (!settings.companionConsent) ...[
                    _Consent(
                      onYes: () {
                        unawaited(ref.read(settingsProvider.notifier).patch((current) => current.copyWith(companionConsent: true)));
                      },
                      onNo: () {},
                    ),
                    const SizedBox(height: SnapSpace.s3),
                  ],
                  if (session.turns.isEmpty) ...[
                    Text(CompanionCopy.empty, style: SnapType.body.copyWith(color: colors.text)),
                    const SizedBox(height: SnapSpace.s3),
                    Wrap(
                      spacing: SnapSpace.s2,
                      runSpacing: SnapSpace.s2,
                      children: [
                        for (var i = 0; i < CompanionCopy.suggestions.length; i++)
                          _Pill(
                            key: Key('companion-chip-$i'),
                            label: CompanionCopy.suggestions[i],
                            fill: palette.fasting,
                            ink: palette.ink,
                            onTap: _busy ? null : () => _ask(CompanionCopy.suggestions[i]),
                          ),
                      ],
                    ),
                  ],
                  for (var i = 0; i < session.turns.length; i++) ...[
                    CompanionArrive(
                      child: _Card(
                        turn: session.turns[i],
                        gentle: settings.gentle,
                        marked: i == session.turns.length - 1,
                        onConfirm: _confirm,
                      ),
                    ),
                    const SizedBox(height: SnapSpace.s2),
                  ],
                ],
              ),
            ),
            const SizedBox(height: SnapSpace.s2),
            _Composer(
              input: _input,
              focus: _focus,
              hasText: _hasText,
              busy: _busy,
              onSend: () => _ask(_input.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.badge});

  final String badge;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final stops = CompanionPaint.heroStops(palette, colors);
    final title = CompanionPaint.titleOn(palette, colors);
    return RepaintBoundary(
      key: const Key('companion-hero-shot'),
      child: DecoratedBox(
      key: const Key('companion-hero'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SnapRadius.card),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: stops),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SnapSpace.s4),
        child: Row(
          children: [
            const CompanionMark(),
            const SizedBox(width: SnapSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(CompanionCopy.title, style: SnapType.stageTitle.copyWith(color: title)),
                  const SizedBox(height: SnapSpace.s2),
                  DecoratedBox(
                    key: const Key('companion-badge'),
                    decoration: BoxDecoration(color: palette.fasting, borderRadius: BorderRadius.circular(SnapRadius.pill)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s3, vertical: SnapSpace.s2),
                      child: Text(badge, style: SnapType.label.copyWith(color: palette.ink)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.input, required this.focus, required this.hasText, required this.busy, required this.onSend});

  final TextEditingController input;
  final FocusNode focus;
  final bool hasText;
  final bool busy;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final enabled = hasText && !busy;
    final pair = CompanionPaint.sendPair(enabled: enabled, palette: palette, colors: colors);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(SnapRadius.pill),
              border: Border.all(color: colors.hairline),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    if (!hasText)
                      Text(
                        CompanionCopy.hint,
                        key: const Key('companion-hint'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SnapType.body.copyWith(color: colors.label),
                      ),
                    Semantics(
                      label: CompanionCopy.inputLabel,
                      textField: true,
                      child: EditableText(
                        key: const Key('companion-input'),
                        controller: input,
                        focusNode: focus,
                        style: SnapType.body.copyWith(color: colors.text),
                        cursorColor: palette.fasting,
                        backgroundCursorColor: colors.card,
                        maxLines: 1,
                        onSubmitted: enabled ? (_) => onSend() : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: SnapSpace.s2),
        Semantics(
          button: true,
          enabled: enabled,
          label: CompanionCopy.send,
          excludeSemantics: true,
          child: TapTarget(
            key: const Key('companion-send'),
            onTap: enabled ? onSend : null,
            child: DecoratedBox(
              decoration: BoxDecoration(color: pair.fill, shape: BoxShape.circle),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(FLucideIcons.send, size: SnapIcon.row, color: pair.icon, semanticLabel: CompanionCopy.send),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.label, required this.fill, required this.ink, required this.onTap});

  final String label;
  final Color fill;
  final Color ink;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(SnapRadius.pill)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s3),
            child: Text(label, style: SnapType.label.copyWith(color: ink)),
          ),
        ),
      ),
    );
  }
}

class _Consent extends StatelessWidget {
  const _Consent({required this.onYes, required this.onNo});

  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(CompanionCopy.consentBody, style: SnapType.body.copyWith(color: colors.text)),
          const SizedBox(height: SnapSpace.s3),
          _Chip(key: const Key('companion-consent-yes'), label: CompanionCopy.consentYes, fill: palette.fasting, ink: palette.ink, onTap: onYes),
          const SizedBox(height: SnapSpace.s2),
          _Chip(key: const Key('companion-consent-no'), label: CompanionCopy.consentNo, fill: colors.card, ink: colors.text, onTap: onNo),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.turn, required this.gentle, required this.marked, required this.onConfirm});

  final CompanionTurn turn;
  final bool gentle;
  final bool marked;
  final Future<void> Function(String protocolId) onConfirm;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final user = turn.role == 'user';
    final decline = turn.topic == 'decline';
    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.92),
        child: DecoratedBox(
          key: !marked || user ? null : (decline ? const Key('companion-decline') : const Key('companion-answer')),
          decoration: BoxDecoration(
            color: user ? palette.fasting : colors.card,
            borderRadius: BorderRadius.circular(SnapRadius.card),
            border: Border.all(color: user ? palette.fasting : colors.hairline),
          ),
          child: Padding(
            padding: const EdgeInsets.all(SnapSpace.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(turn.text, style: SnapType.body.copyWith(color: user ? palette.ink : colors.text)),
                if (!user && turn.suggestion != null) ...[
                  const SizedBox(height: SnapSpace.s3),
                  _Chip(
                    key: const Key('companion-confirm'),
                    label: gentle ? CompanionCopy.confirmGentle : CompanionCopy.confirm,
                    fill: palette.fasting,
                    ink: palette.ink,
                    onTap: () {
                      unawaited(onConfirm(turn.suggestion!));
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, required this.fill, required this.ink, required this.onTap});

  final String label;
  final Color fill;
  final Color ink;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: onTap == null ? SnapColors.of(context).sheet : fill,
            borderRadius: BorderRadius.circular(SnapRadius.recess),
            border: Border.all(color: SnapColors.of(context).hairline),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s3, vertical: SnapSpace.s2),
              child: Center(child: Text(label, textAlign: TextAlign.center, style: SnapType.body.copyWith(color: ink))),
            ),
          ),
        ),
      ),
    );
  }
}
