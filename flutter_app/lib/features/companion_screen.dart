import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/companion_sync.dart';
import '../data/db.dart';
import '../data/settings.dart';
import '../domain/companion.dart';
import '../domain/entitlement.dart';
import '../domain/surface_copy.dart';
import '../domain/day.dart';
import '../domain/fasting.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/snap_motion.dart';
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
  var _handoffConfirmed = false;
  var _busy = false;
  var _hasText = false;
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
  }

  Future<void> _ask(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _busy) return;
    final settings = ref.read(settingsProvider);
    final session = ref.read(companionSessionProvider);
    session.add(CompanionTurn(role: 'user', text: text, topic: 'log'));
    _input.clear();
    setState(() => _busy = true);
    final uid = ref.read(companionAuthProvider);
    if (AccountHandoff.blocks(ownerUid: settings.ownerUid, locked: settings.localLocked, nextUid: uid, confirmed: _handoffConfirmed)) {
      final yes = await _confirmHandoff();
      if (!mounted) return;
      if (yes != true || uid == null) {
        setState(() => _busy = false);
        return;
      }
      _handoffConfirmed = true;
      await ref.read(settingsProvider.notifier).patch((current) => current.copyWith(ownerUid: uid, localLocked: false));
    } else if (uid != null && uid.isNotEmpty && settings.ownerUid.isEmpty) {
      await ref.read(settingsProvider.notifier).patch((current) => current.copyWith(ownerUid: uid, localLocked: false));
    }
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
      signedIn: ref.read(companionAuthProvider) != null,
      consent: settings.companionConsent,
      cloud: ref.read(companionCloudProvider),
    );
    if (!mounted) return;
    session.add(CompanionTurn(
      role: 'companion',
      text: outcome.reply.text,
      topic: outcome.reply.topic,
      suggestion: outcome.reply.suggestion,
      fromCloud: outcome.usedCloud,
    ));
    setState(() {
      _busy = false;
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

  void _keep() {
    ref.read(companionSessionProvider).add(const CompanionTurn(role: 'companion', text: CompanionCopy.kept, topic: 'fasting'));
    setState(() {});
  }

  Future<bool?> _confirmHandoff() {
    final colors = SnapColors.of(context);
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(SnapRadius.card)),
        title: Text('Use this account', style: SnapType.sectionTitle.copyWith(color: colors.text)),
        content: Text(SurfaceCopy.accountHandoff, style: SnapType.body.copyWith(color: colors.text)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text('Not now', style: TextStyle(color: colors.text))),
          TextButton(
            key: const Key('companion-handoff-yes'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Send with this account', style: TextStyle(color: colors.text)),
          ),
        ],
      ),
    );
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
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final uid = ref.watch(companionAuthProvider);
    _bind(uid);
    final colors = SnapColors.of(context);
    final facts = _facts(
      settings,
      ref.watch(mealsProvider).asData?.value ?? const <MealRow>[],
      ref.watch(fastsProvider).asData?.value ?? const <FastRow>[],
      ref.watch(waterProvider).asData?.value ?? const <WaterRow>[],
    );
    final session = ref.watch(companionSessionProvider);
    final signedOut = uid == null;
    final canClear = !signedOut && settings.companionConsent;
    final talking = session.turns.isNotEmpty;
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
        padding: EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapSpace.s4 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          children: [
            Expanded(
              child: talking
                  ? ListView(
                      physics: SnapScroll.physics,
                      padding: const EdgeInsets.only(top: SnapSpace.s4, bottom: SnapSpace.s4),
                      children: [
                        for (var i = 0; i < session.turns.length; i++) ...[
                          CompanionArrive(
                            child: _Card(
                              turn: session.turns[i],
                              gentle: settings.gentle,
                              marked: i == session.turns.length - 1 && !_busy,
                              onConfirm: _confirm,
                              onKeep: _keep,
                            ),
                          ),
                          const SizedBox(height: SnapSpace.s4),
                        ],
                        if (_busy) const _Typing(),
                      ],
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        return SingleChildScrollView(
                          physics: SnapScroll.physics,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: constraints.maxHeight),
                            child: Center(
                              child: _Welcome(
                                waterLow: facts.waterLow,
                                signedOut: signedOut,
                                needsConsent: !signedOut && !settings.companionConsent,
                                busy: _busy,
                                onAsk: _ask,
                                onYes: () {
                                  unawaited(ref.read(settingsProvider.notifier).patch((current) => current.copyWith(companionConsent: true)));
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: SnapSpace.s3),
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

class _Welcome extends StatelessWidget {
  const _Welcome({
    required this.waterLow,
    required this.signedOut,
    required this.needsConsent,
    required this.busy,
    required this.onAsk,
    required this.onYes,
  });

  final bool waterLow;
  final bool signedOut;
  final bool needsConsent;
  final bool busy;
  final Future<void> Function(String text) onAsk;
  final VoidCallback onYes;

  static const _icons = <IconData>[FLucideIcons.sun, FLucideIcons.calendar, FLucideIcons.bookOpen];

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Emblem(),
        const SizedBox(height: SnapSpace.s5),
        Text(
          CompanionCopy.greeting,
          textAlign: TextAlign.center,
          style: SnapType.stageTitle.copyWith(color: colors.text, height: 1.2),
        ),
        const SizedBox(height: SnapSpace.s2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FLucideIcons.lock, size: SnapIcon.row, color: colors.label),
            const SizedBox(width: SnapSpace.s2),
            Text(CompanionCopy.privateBadge, key: const Key('companion-badge'), style: SnapType.caption.copyWith(color: colors.label)),
          ],
        ),
        if (waterLow) ...[
          const SizedBox(height: SnapSpace.s2),
          Text(CompanionCopy.quietWater, key: const Key('companion-quiet'), style: SnapType.caption.copyWith(color: const Color(0xFF6B7785))),
        ],
        if (signedOut) ...[
          const SizedBox(height: SnapSpace.s4),
          Text(CompanionCopy.signIn, key: const Key('companion-signin'), textAlign: TextAlign.center, style: SnapType.body.copyWith(color: colors.text, height: 1.45)),
        ] else if (needsConsent) ...[
          const SizedBox(height: SnapSpace.s4),
          _Consent(onYes: onYes, onNo: () {}),
        ],
        const SizedBox(height: SnapSpace.s6),
        for (var i = 0; i < CompanionCopy.suggestions.length; i++) ...[
          _Suggest(
            key: Key('companion-chip-$i'),
            icon: _icons[i],
            title: CompanionCopy.suggestions[i],
            hint: CompanionCopy.suggestionHints[i],
            onTap: busy ? null : () => onAsk(CompanionCopy.suggestions[i]),
          ),
          if (i != CompanionCopy.suggestions.length - 1) const SizedBox(height: SnapSpace.s2),
        ],
      ],
    );
  }
}

class _Emblem extends StatelessWidget {
  const _Emblem();

  @override
  Widget build(BuildContext context) {
    final glow = SnapPalette.of(context).fasting;
    return RepaintBoundary(
      key: const Key('companion-hero-shot'),
      child: DecoratedBox(
        key: const Key('companion-hero'),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [glow.withValues(alpha: 0.34), glow.withValues(alpha: 0.12)],
          ),
          border: Border.all(color: glow.withValues(alpha: 0.45), width: 1.5),
        ),
        child: const SizedBox(
          width: 104,
          height: 104,
          child: Center(child: CompanionMark(key: Key('companion-mark'), size: 64)),
        ),
      ),
    );
  }
}

class _Suggest extends StatelessWidget {
  const _Suggest({super.key, required this.icon, required this.title, required this.hint, required this.onTap});

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: title,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300, minHeight: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.sheet,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: colors.hairline),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s3),
              child: Row(
                children: [
                  Icon(icon, size: SnapIcon.row, color: palette.fasting),
                  const SizedBox(width: SnapSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: SnapType.body.copyWith(color: colors.text, fontWeight: FontWeight.w600, height: 1.3)),
                        const SizedBox(height: SnapSpace.s1),
                        Text(hint, maxLines: 1, overflow: TextOverflow.ellipsis, style: SnapType.caption.copyWith(color: colors.label)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colors.hairline),
        boxShadow: [BoxShadow(color: colors.lift, blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s2, SnapSpace.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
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
                        style: SnapType.body.copyWith(color: colors.text, height: 1.4),
                        cursorColor: palette.fasting,
                        backgroundCursorColor: colors.card,
                        minLines: 1,
                        maxLines: 4,
                        onSubmitted: enabled ? (_) => onSend() : null,
                      ),
                    ),
                  ],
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
                    child: Icon(Icons.arrow_upward_rounded, size: SnapIcon.header, color: pair.icon, semanticLabel: CompanionCopy.send),
                  ),
                ),
              ),
            ),
          ],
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
          Text(CompanionCopy.consentBody, style: SnapType.body.copyWith(color: colors.text, height: 1.45)),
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
  const _Card({required this.turn, required this.gentle, required this.marked, required this.onConfirm, required this.onKeep});

  final CompanionTurn turn;
  final bool gentle;
  final bool marked;
  final Future<void> Function(String protocolId) onConfirm;
  final VoidCallback onKeep;

  static const _grounded = {'fasting', 'food', 'water', 'sleep', 'mood', 'log'};

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    final user = turn.role == 'user';
    final decline = turn.topic == 'decline';
    final key = !marked || user ? null : (decline ? const Key('companion-decline') : const Key('companion-answer'));
    if (user) {
      return Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.alphaBlend(palette.fasting.withValues(alpha: 0.16), colors.card),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomLeft: Radius.circular(22),
                bottomRight: Radius.circular(8),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s4, vertical: SnapSpace.s3),
              child: Text(turn.text, style: SnapType.body.copyWith(color: colors.text, height: 1.45)),
            ),
          ),
        ),
      );
    }
    final grounded = turn.fromCloud && _grounded.contains(turn.topic);
    return Row(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(padding: EdgeInsets.only(top: SnapSpace.s1), child: CompanionMark(size: 28)),
        const SizedBox(width: SnapSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(turn.text, style: SnapType.body.copyWith(color: colors.text, height: 1.55)),
              if (grounded) ...[
                const SizedBox(height: SnapSpace.s2),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(SnapRadius.pill),
                    border: Border.all(color: colors.hairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: SnapSpace.s2, vertical: SnapSpace.s1),
                    child: Text(CompanionCopy.fromLog, style: SnapType.caption.copyWith(color: colors.label)),
                  ),
                ),
              ],
              if (turn.suggestion != null) ...[
                const SizedBox(height: SnapSpace.s3),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.sheet,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: colors.hairline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(SnapSpace.s3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          gentle ? CompanionCopy.shorterWindow : turn.suggestion!,
                          style: SnapType.sectionTitle.copyWith(color: colors.text),
                        ),
                        const SizedBox(height: SnapSpace.s1),
                        Text(CompanionCopy.proposalHint, style: SnapType.caption.copyWith(color: colors.label)),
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
                        const SizedBox(height: SnapSpace.s2),
                        _Quiet(key: const Key('companion-keep'), label: CompanionCopy.keepCurrent, onTap: onKeep),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) {
    if (SnapMotion.reduced(context)) return const _Dots(phase: 0, still: true);
    return const _TypingMotion();
  }
}

class _TypingMotion extends StatefulWidget {
  const _TypingMotion();

  @override
  State<_TypingMotion> createState() => _TypingMotionState();
}

class _TypingMotionState extends State<_TypingMotion> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => _Dots(phase: _controller.value, still: false),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.phase, required this.still});

  final double phase;
  final bool still;

  @override
  Widget build(BuildContext context) {
    final color = SnapColors.of(context).label;
    return Row(
      key: const Key('companion-typing'),
      children: [
        const SizedBox(width: 40),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Opacity(
              opacity: still ? 1 : 0.35 + 0.65 * _wave(phase, i),
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: const SizedBox(width: 7, height: 7),
              ),
            ),
          ),
      ],
    );
  }

  static double _wave(double phase, int index) {
    final shifted = (phase + index / 3) % 1;
    return shifted < 0.5 ? shifted * 2 : (1 - shifted) * 2;
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: TapTarget(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(child: Text(label, style: SnapType.body.copyWith(color: colors.label))),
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
