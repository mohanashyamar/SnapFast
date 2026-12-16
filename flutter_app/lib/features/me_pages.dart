import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../config.dart';
import '../credits.dart';
import '../data/settings.dart';
import '../domain/cuisine.dart';
import '../domain/nutrients.dart';
import '../data/db.dart';
import '../domain/fasting.dart';
import '../domain/presets.dart';
import '../domain/prayer.dart';
import '../platform/billing.dart';
import '../platform/wallpaper.dart';
import '../domain/platform_guidance.dart';
import '../platform/health_share.dart';
import '../domain/rhythm.dart';
import '../domain/surface_copy.dart';
import '../platform/crash_report.dart';
import '../platform/haptics.dart';
import '../widgets/pro_offer.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';
import '../widgets/fast_import_sheet.dart';
import '../widgets/snap_scene.dart';
import '../widgets/stage_dial.dart';
import 'me_hub.dart';
import 'rhythm_plan_card.dart';

class MePage extends StatelessWidget {
  const MePage({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return FScaffold(
      header: FHeader.nested(
        title: Text(title),
        prefixes: [FHeaderAction(icon: const Icon(FLucideIcons.chevronLeft, size: SnapIcon.header), onPress: () => context.pop())],
      ),
      child: ListView(
        physics: SnapScroll.physics,
        scrollCacheExtent: const ScrollCacheExtent.pixels(700),
        padding: const EdgeInsets.fromLTRB(SnapSpace.s4, SnapSpace.s2, SnapSpace.s4, SnapInsets.bottom),
        children: children,
      ),
    );
  }
}

/// A button label that shrinks inside FButton's row instead of overflowing it.
class _FitLabel extends StatelessWidget {
  const _FitLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
    );
  }
}

class MeNotice extends StatelessWidget {
  const MeNotice(this.notice, {super.key});

  final String? notice;

  @override
  Widget build(BuildContext context) {
    if (notice == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(notice!, key: const Key('me-notice')),
    );
  }
}

int _shiftMinute(int minute, int delta) {
  final next = (minute + delta) % 1440;
  return next < 0 ? next + 1440 : next;
}

String _weekChip(int day, Settings settings, bool calm) {
  const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  final id = PresetBook.readDay(settings.weekPlan, day);
  if (id.isEmpty) return '${letters[day - 1]} Plan';
  final preset = PresetBook.byId(settings.savedPresets, id, fallback: FastPreset.builtIn[2]);
  return '${letters[day - 1]} ${calm ? preset.calmLabel : preset.label}';
}

String _calmProtocol(Protocol protocol) => switch (protocol.id) {
      '12:12' => 'Balanced',
      '14:10' => 'Shorter',
      '16:8' => 'Steady',
      '18:6' => 'Longer',
      'OMAD' => 'One meal',
      '5:2' => 'Two easy days',
      'custom' => 'Your plan',
      _ => 'A plan',
    };

String meClock(int minute) {
  final h = (minute ~/ 60) % 24;
  final m = minute % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

String meClockMs(int ms) {
  final time = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} ${meClock(time.hour * 60 + time.minute)}';
}

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(meHubProvider);
    final settings = ref.watch(settingsProvider);
    final account = ref.watch(accountProvider);
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) => MePage(
        title: 'Account & Backup',
        children: [
          MeNotice(hub.notice),
          FSwitch(
            value: settings.visionConsent,
            label: const Text('Allow meal photo analysis'),
            onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(visionConsent: v)),
          ),
          const MicroLabel('Sign in'),
          const SizedBox(height: 8),
          Text(account.configured ? 'Firebase is configured for this build.' : 'Account stays signed out until Firebase is configured for this build.', style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          FButton(key: const Key('google-sign-in'), variant: .outline, onPress: hub.google, child: const _FitLabel('Continue with Google')),
          if (account.configured) ...[
            const SizedBox(height: 8),
            FTextField(control: .managed(controller: hub.email), label: const Text('Email'), keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 8),
            FTextField(control: .managed(controller: hub.password), label: const Text('Password'), obscureText: true),
            const SizedBox(height: 8),
            FButton(onPress: () => hub.run(() => account.signInEmail(hub.email.text, hub.password.text)), child: const Text('Email sign in')),
            const SizedBox(height: 8),
            FButton(variant: .ghost, onPress: () => hub.run(account.signInAnonymous), child: const Text('Anonymous id for scans')),
            const SizedBox(height: 8),
            FButton(variant: .ghost, onPress: () => hub.run(account.signOut), child: const Text('Sign out')),
          ],
          const SizedBox(height: 12),
          const MicroLabel('Backup'),
          const SizedBox(height: 8),
          if (!account.configured)
            Text(SurfaceCopy.backupOffline, style: SnapType.body.copyWith(color: SnapColors.of(context).text))
          else ...[
            Text('${PlatformGuidance.backupPassword} Photos and keys stay on this phone. ${PlatformGuidance.backupSignedOut}', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
            const SizedBox(height: 8),
            FTextField(control: .managed(controller: hub.backupPassword), label: const Text('Backup password'), obscureText: true),
          ],
          const SizedBox(height: 8),
          FButton(key: const Key('backup-upload'), variant: .outline, onPress: !account.configured || !account.canBackup ? null : hub.upload, child: const _FitLabel('Back up')),
          const SizedBox(height: 8),
          FButton(key: const Key('backup-restore'), variant: .outline, onPress: account.configured ? hub.download : null, child: const _FitLabel('Restore')),
          const SizedBox(height: 16),
          const MicroLabel('Export'),
          const SizedBox(height: 8),
          FButton(
            key: const Key('export-local'),
            variant: .outline,
            onPress: hub.exportLocal,
            child: const _FitLabel('Save JSON and CSV'),
          ),
          const SizedBox(height: 8),
          FButton(
            key: const Key('export-share'),
            variant: .outline,
            onPress: hub.shareCsv,
            child: const _FitLabel('Share CSV'),
          ),
          const SizedBox(height: 8),
          FButton(
            key: const Key('restore-local'),
            variant: .outline,
            onPress: hub.importLocal,
            child: const _FitLabel('Restore saved JSON'),
          ),
          const SizedBox(height: 12),
          const MicroLabel('Import', key: Key('import-heading')),
          const SizedBox(height: 8),
          Text('Bring fasts from a Zero or Fasty CSV. A preview comes first.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          const SizedBox(height: 8),
          FButton(
            key: const Key('import-fasts'),
            variant: .outline,
            onPress: () async {
              final existing = await ref.read(dbProvider).allFasts();
              if (!context.mounted) return;
              await showSnapSheet<void>(
                context: context,
                title: 'Import fasts',
                expand: true,
                child: FastImportSheet(
                  existingStartMs: [for (final row in existing) row.startMs],
                  gentle: ref.read(settingsProvider).gentle,
                  onAdd: (rows) {
                    final db = ref.read(dbProvider);
                    for (final row in rows) {
                      unawaited(db.insertFast(FastRowsCompanion.insert(
                        startMs: row.start.millisecondsSinceEpoch,
                        endMs: Value(row.end.millisecondsSinceEpoch),
                        targetHours: row.hours.clamp(1, 72),
                        protocolId: 'imported',
                      )));
                    }
                  },
                ),
              );
            },
            child: const _FitLabel('Import fast history'),
          ),
          const SizedBox(height: SnapSpace.s8),
          const MicroLabel('Delete account'),
          const SizedBox(height: 8),
          if (!account.canBackup) ...[
            Text(
              account.configured ? SurfaceCopy.accountMissing : SurfaceCopy.accountOffline,
              style: SnapType.body.copyWith(color: SnapColors.of(context).text),
            ),
            const SizedBox(height: 8),
          ],
          FButton(
            key: const Key('delete-account'),
            variant: account.canBackup ? .destructive : .outline,
            onPress: account.canBackup
                ? () => showSnapSheet<void>(
                      context: context,
                      title: 'Delete account',
                      child: _DeleteAccountSheet(onDelete: hub.deleteSignedInAccount),
                    )
                : null,
            child: const _FitLabel('Delete account'),
          ),
        ],
      ),
    );
  }
}

class ProPage extends ConsumerWidget {
  const ProPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(meHubProvider);
    final settings = ref.watch(settingsProvider);
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) => MePage(
        title: 'SnapFast Pro',
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  SnapPalette.of(context).fasting.withValues(alpha: 0.28),
                  SnapColors.of(context).card,
                ],
              ),
              borderRadius: BorderRadius.circular(SnapRadius.card),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(child: SnapMark(size: 64)),
            ),
          ),
          const SizedBox(height: SnapSpace.s4),
          const _ProBenefit(icon: FLucideIcons.timer, text: 'A quiet timer on this phone.'),
          const _ProBenefit(icon: FLucideIcons.camera, text: 'Meal photos stay on this phone.'),
          const _ProBenefit(icon: FLucideIcons.ban, text: 'There are no ads.'),
          const SizedBox(height: SnapSpace.s4),
          MeNotice(hub.notice),
          _PlanPicker(hub: hub, haptics: settings.haptics),
          Padding(
            padding: const EdgeInsets.only(top: SnapSpace.s3),
            child: Text(SurfaceCopy.proNote, key: const Key('pro-note'), style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          ),
          if (BillingLogic.stagingPreviewAllowed(debugMode: kDebugMode, packageName: hub.facts.packageName)) ...[
            const SizedBox(height: SnapSpace.s4),
            _DebugFold(
              child: FSwitch(
                value: settings.premium,
                label: const Text(SurfaceCopy.proPreview),
                description: const Text(SurfaceCopy.proPreviewNote),
                onChange: settings.premiumSource == 'store'
                    ? null
                    : (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(premium: v, premiumSource: v ? 'preview' : '')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlanPicker extends StatefulWidget {
  const _PlanPicker({required this.hub, required this.haptics});

  final MeHub hub;
  final bool haptics;

  @override
  State<_PlanPicker> createState() => _PlanPickerState();
}

class _PlanPickerState extends State<_PlanPicker> {
  String selected = BillingLogic.yearly;

  @override
  Widget build(BuildContext context) {
    final hub = widget.hub;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProOfferCard(
          icon: FLucideIcons.sparkles,
          title: SurfaceCopy.proYearly,
          price: _planPrice(hub, BillingLogic.yearly, SurfaceCopy.proYearlyDetail),
          waiting: false,
          buttonKey: const Key('pro-yearly-plan'),
          primary: true,
          badge: _planListed(hub, BillingLogic.yearly),
          selected: selected == BillingLogic.yearly,
          showButton: false,
          onPress: () => setState(() => selected = BillingLogic.yearly),
        ),
        const SizedBox(height: SnapSpace.s3),
        ProOfferCard(
          icon: FLucideIcons.calendar,
          title: SurfaceCopy.proMonthly,
          price: _planPrice(hub, BillingLogic.monthly, SurfaceCopy.proMonthlyDetail),
          waiting: false,
          buttonKey: const Key('pro-monthly'),
          selected: selected == BillingLogic.monthly,
          showButton: false,
          onPress: () => setState(() => selected = BillingLogic.monthly),
        ),
        const SizedBox(height: SnapSpace.s3),
        ProOfferCard(
          icon: FLucideIcons.infinity,
          title: SurfaceCopy.proLifetime,
          price: _planPrice(hub, BillingLogic.lifetime, SurfaceCopy.proLifetimeDetail),
          waiting: false,
          buttonKey: const Key('pro-lifetime'),
          selected: selected == BillingLogic.lifetime,
          showButton: false,
          onPress: () => setState(() => selected = BillingLogic.lifetime),
        ),
        const SizedBox(height: SnapSpace.s4),
        if (hub.plans.isEmpty) ...[
          Text(
            SurfaceCopy.proPricesPending,
            key: const Key('pro-prices'),
            textAlign: TextAlign.center,
            style: SnapType.body.copyWith(color: SnapColors.of(context).label),
          ),
          const SizedBox(height: SnapSpace.s3),
        ],
        SnapButton(
          key: const Key('pro-yearly'),
          expand: true,
          label: 'Continue',
          onPress: hub.plans.any((plan) => plan.basePlanId == selected)
              ? () {
                  unawaited(HapticsService.play(context, SnapHaptic.confirm, enabled: widget.haptics));
                  unawaited(hub.buy(selected));
                }
              : null,
        ),
        const SizedBox(height: SnapSpace.s2),
        Center(
          child: TapTarget(
            key: const Key('pro-restore'),
            onTap: () {
              unawaited(HapticsService.play(context, SnapHaptic.light, enabled: widget.haptics));
              unawaited(hub.restore());
            },
            child: Text(SurfaceCopy.proRestore, style: SnapType.label.copyWith(color: SnapPalette.of(context).fasting)),
          ),
        ),
      ],
    );
  }
}

String _planPrice(MeHub hub, String id, String descriptor) {
  final plan = hub.plans.where((item) => item.basePlanId == id).firstOrNull;
  if (plan == null) return descriptor;
  return plan.hasTrial ? '${plan.price} · 7 day trial' : plan.price;
}

bool _planListed(MeHub hub, String id) => hub.plans.any((plan) => plan.basePlanId == id);

class _DeleteAccountSheet extends StatefulWidget {
  const _DeleteAccountSheet({required this.onDelete});

  final Future<void> Function() onDelete;

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  final typed = TextEditingController();
  var busy = false;

  @override
  void initState() {
    super.initState();
    typed.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    typed.removeListener(_refresh);
    typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = typed.text.trim() == 'DELETE' && !busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('This deletes the signed-in account and the cloud backup, then clears the log on this phone. It cannot be undone.', style: SnapType.body.copyWith(color: SnapColors.of(context).text)),
        const SizedBox(height: 8),
        FTextField(
          key: const Key('delete-account-word'),
          control: .managed(controller: typed),
          label: const Text('Type DELETE'),
        ),
        const SizedBox(height: 8),
        SnapButton(
          key: const Key('delete-account-confirm'),
          expand: true,
          label: 'Delete account',
          onPress: ready
              ? () async {
                  setState(() => busy = true);
                  await widget.onDelete();
                  if (context.mounted) Navigator.of(context).pop();
                }
              : null,
        ),
      ],
    );
  }
}

class _DebugFold extends StatefulWidget {
  const _DebugFold({required this.child});

  final Widget child;

  @override
  State<_DebugFold> createState() => _DebugFoldState();
}

class _DebugFoldState extends State<_DebugFold> {
  var open = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TapTarget(
          onTap: () => setState(() => open = !open),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(open ? 'Hide debug' : 'Debug', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          ),
        ),
        if (open) widget.child,
      ],
    );
  }
}

class FastingSettingsPage extends ConsumerWidget {
  const FastingSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final calm = settings.hideScores;
    return MePage(
      title: 'Fasting & Eating Window',
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final protocol in Protocol.all)
              FButton(
                variant: settings.protocolId == protocol.id ? .primary : .outline,
                onPress: FastingEngine.protocolAllowed(protocol, gentleSupport: settings.gentleSupport)
                    ? () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(protocolId: protocol.id))
                    : null,
                child: Text(calm ? _calmProtocol(protocol) : protocol.label),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const MicroLabel('Presets'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in PresetBook.all(settings.savedPresets))
              PillButton(
                key: Key('preset-${preset.id}'),
                label: calm ? preset.calmLabel : preset.label,
                selected: settings.protocolId == preset.id,
                enabled: FastingEngine.protocolAllowed(Protocol.of(preset.isCustom ? 'custom' : preset.id), gentleSupport: settings.gentleSupport),
                onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(
                      protocolId: preset.isCustom ? 'custom' : preset.id,
                      customFastHours: preset.fastHours > 0 ? preset.fastHours : s.customFastHours,
                      eatingStartMinute: preset.eatStartMinute >= 0 ? preset.eatStartMinute : s.eatingStartMinute,
                    )),
              ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final raw = constraints.maxWidth;
            final width = raw.isFinite ? (raw - 72).clamp(48.0, raw) : 200.0;
            return FButton(
              key: const Key('preset-save'),
              variant: .outline,
              mainAxisSize: .max,
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(
                    savedPresets: PresetBook.addSaved(s.savedPresets, fastHours: FastingEngine.fastHours(s.fasting), eatStartMinute: s.eatingStartMinute),
                  )),
              child: SizedBox(width: width, child: const Text('Save this window', textAlign: TextAlign.center, maxLines: 2)),
            );
          },
        ),
        const SizedBox(height: 12),
        const Text('Weekly reminders', style: SnapType.body),
        const SizedBox(height: 4),
        Text('A quiet note before the window opens and closes.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        const SizedBox(height: 8),
        FSwitch(
          key: const Key('week-plan'),
          value: settings.weekPlanOn,
          semanticsLabel: 'Weekly reminders',
          onChange: (value) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(weekPlanOn: value)),
        ),
        if (settings.weekPlanOn) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var day = 1; day <= 7; day++)
                PillButton(
                  key: Key('week-day-$day'),
                  label: _weekChip(day, settings, calm),
                  selected: PresetBook.readDay(settings.weekPlan, day).isNotEmpty,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(weekPlan: PresetBook.cycleDay(s.weekPlan, s.savedPresets, day))),
                ),
            ],
          ),
        ],
        if (!settings.faith) ...[
          const SizedBox(height: 12),
          const Text('Stage notes', style: SnapType.body),
          const SizedBox(height: 4),
          Text('Optional. A quiet note when a rough label is reached.', style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
          const SizedBox(height: 8),
          FSwitch(
            key: const Key('stage-alerts'),
            value: settings.stageAlerts,
            semanticsLabel: 'Stage notes',
            onChange: (value) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(stageAlerts: value)),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FButton(
              variant: .outline,
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: (s.eatingStartMinute - 60 + 1440) % 1440)),
              child: Text(calm ? 'Earlier' : '-1 h'),
            ),
            Text(calm ? 'Window start' : 'Window starts ${meClock(settings.eatingStartMinute)}', style: calm ? SnapType.body : const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
            FButton(
              variant: .outline,
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: (s.eatingStartMinute + 60) % 1440)),
              child: Text(calm ? 'Later' : '+1 h'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FButton(
              variant: .outline,
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget - 250).clamp(250, 5000))),
              child: const Text('Goal −'),
            ),
            Text(calm ? 'Water goal' : '${settings.waterTarget} ml', style: calm ? SnapType.body : const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
            FButton(
              variant: .outline,
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget + 250).clamp(250, 5000))),
              child: const Text('Goal +'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          settings.faith
              ? 'The window follows suhoor and iftar. A pause is not a miss.'
              : settings.gentle
                  ? 'Shift the window gently. Numbers stay tucked away.'
                  : 'Each step moves the window by an hour, or the water goal by 250 ml.',
          style: SnapType.caption.copyWith(color: SnapColors.of(context).label, height: 1.35),
        ),
        const SizedBox(height: 8),
        const RhythmPlanCard(showShift: false),
        const SizedBox(height: 8),
        Text('Faith fasting times', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
        Wrap(
          spacing: 8,
          children: [
            for (final mode in ['auto', 'on', 'off'])
              FButton(
                variant: settings.ramadanMode == mode ? .primary : .outline,
                onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(ramadanMode: mode)),
                child: Text(switch (mode) { 'on' => 'On', 'off' => 'Off', _ => 'Auto' }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        FButton(
          variant: .outline,
          onPress: () => showSnapSheet<void>(
            context: context,
            title: 'City',
            expand: true,
            child: _CitySearch(current: settings.cityId),
          ),
          child: Text(settings.cityId),
        ),
      ],
    );
  }
}

class FoodPage extends ConsumerWidget {
  const FoodPage({super.key});

  static const prefs = ['vegetarian', 'vegan', 'jain', 'halal', 'no_pork', 'no_beef', 'no_alcohol', 'no_egg', 'nuts', 'gluten', 'dairy', 'seafood'];
  static const places = ['AE', 'SA', 'US', 'GB', 'DE', 'FR', 'ES', 'BR', 'MX', 'TR', 'ID', 'IN', 'JP', 'PK', 'EG', 'CN', 'MY', 'RU'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MePage(
      title: 'Food & Cuisines',
      children: [
        Text('Cuisine', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FButton(
              variant: settings.cuisineId.isEmpty ? .primary : .outline,
              onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(cuisineId: '')),
              child: const Text('All'),
            ),
            for (final id in CuisineDb.cuisines)
              FButton(
                variant: settings.cuisineId == id ? .primary : .outline,
                onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(cuisineId: id)),
                child: Text(CuisineDb.labels[id] ?? id),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Places', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final country in places)
              FButton(
                variant: settings.regions.any((r) => r == country || r.startsWith('$country/')) ? .primary : .outline,
                onPress: () {
                  final next = {...settings.regions};
                  if (next.contains(country)) {
                    next.remove(country);
                  } else {
                    next.add(country);
                  }
                  ref.read(settingsProvider.notifier).patch((s) => s.copyWith(regions: next));
                },
                child: Text(_countryName(country)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text('Diet and allergies', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final pref in prefs)
              FButton(
                variant: settings.foodPrefs.contains(pref) ? .primary : .outline,
                onPress: () {
                  final next = {...settings.foodPrefs};
                  next.contains(pref) ? next.remove(pref) : next.add(pref);
                  ref.read(settingsProvider.notifier).patch((s) => s.copyWith(foodPrefs: next));
                },
                child: Text(pref.replaceAll('_', ' ')),
              ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Daily fiber, sugar, and sodium', style: SnapType.body),
        const SizedBox(height: 4),
        Text(NutrientCopy.quiet, style: SnapType.caption.copyWith(color: SnapColors.of(context).label)),
        const SizedBox(height: 8),
        FSwitch(
          key: const Key('nutrient-toggle'),
          value: settings.showNutrients,
          semanticsLabel: 'Daily fiber, sugar, and sodium',
          onChange: (value) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(showNutrients: value)),
        ),
      ],
    );
  }
}

class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(meHubProvider);
    final settings = ref.watch(settingsProvider);
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) => MePage(
        title: 'Appearance',
        children: [
          _ThemeSegment(
            value: settings.theme,
            onChanged: (mode) {
              unawaited(SnapHaptics.selection(context, enabled: settings.haptics));
              ref.read(settingsProvider.notifier).patch((s) => s.copyWith(theme: mode));
            },
          ),
          const SizedBox(height: SnapSpace.s4),
          _AlignedSwitch(
            switchKey: const Key('haptics-on'),
            value: settings.haptics,
            label: 'Haptics',
            description: 'A light tap when a fast starts, ends, or completes.',
            onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(haptics: v)),
          ),
          _AlignedSwitch(
            switchKey: const Key('crash-reports'),
            value: settings.crashReports && CrashReport.configured,
            enabled: CrashReport.configured,
            label: SurfaceCopy.crashReports,
            description: CrashReport.configured ? SurfaceCopy.crashReportsOn : SurfaceCopy.crashReportsOff,
            onChange: CrashReport.configured
                ? (v) {
                    unawaited(ref.read(settingsProvider.notifier).patch((s) => s.copyWith(crashReports: v)));
                    if (v) {
                      unawaited(CrashReport.start());
                    } else {
                      unawaited(CrashReport.stop());
                    }
                  }
                : null,
          ),
          const SizedBox(height: 10),
          for (final id in SnapPalettes.ids)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TapTarget(
                key: Key('palette-$id'),
                onTap: SnapPalettes.resolve(id, dark: true).premium && !settings.premium
                    ? null
                    : () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(palette: id, materialYou: false)),
                child: Row(
                  children: [
                    _swatch(SnapPalettes.resolve(id, dark: true).fasting),
                    const SizedBox(width: 6),
                    _swatch(SnapPalettes.resolve(id, dark: false).fasting),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        SnapPalettes.resolve(id, dark: true).premium && !settings.premium
                            ? '${SnapPalettes.resolve(id, dark: true).label} · with Pro'
                            : SnapPalettes.resolve(id, dark: true).label,
                        style: SnapType.body.copyWith(color: settings.palette == id ? SnapPalette.of(context).fasting : null),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Indigo, Lavender, and Ocean unlock with the premium preview. Surfaces stay high contrast.', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
          ),
          const SizedBox(height: 10),
          FSwitch(
            key: const Key('material-you'),
            value: settings.materialYou,
            label: const Text('Material You (Wallpaper)'),
            onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(materialYou: v)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(WallpaperAccent.available(hub.facts.sdkInt) ? WallpaperAccent.readyNote : WallpaperAccent.unavailableNote, style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
          ),
          const SizedBox(height: 10),
          Text('Dial finish', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
          const SizedBox(height: 8),
          _finishes(ref, settings),
        ],
      ),
    );
  }
}

/// Light, Dark, and System in one 48 dp control.
class _ThemeSegment extends StatelessWidget {
  const _ThemeSegment({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  static const _modes = [('light', 'Light'), ('dark', 'Dark'), ('system', 'System')];

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final palette = SnapPalette.of(context);
    return DecoratedBox(
      key: const Key('theme-segment'),
      decoration: BoxDecoration(
        color: colors.recess,
        borderRadius: BorderRadius.circular(SnapRadius.pill),
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            for (final mode in _modes)
              Expanded(
                child: _ThemeSegmentButton(
                  id: mode.$1,
                  label: mode.$2,
                  selected: value == mode.$1,
                  fill: palette.fasting,
                  ink: palette.ink,
                  idle: colors.text,
                  onTap: () => onChanged(mode.$1),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSegmentButton extends StatelessWidget {
  const _ThemeSegmentButton({
    required this.id,
    required this.label,
    required this.selected,
    required this.fill,
    required this.ink,
    required this.idle,
    required this.onTap,
  });

  final String id;
  final String label;
  final bool selected;
  final Color fill;
  final Color ink;
  final Color idle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        key: Key('theme-$id'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(SnapSpace.s1),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? fill : const Color(0x00000000),
              borderRadius: BorderRadius.circular(SnapRadius.pill),
            ),
            child: Center(
              child: Text(
                label,
                style: SnapType.body.copyWith(color: selected ? ink : idle, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The helper sits on the same left edge as its label.
class _AlignedSwitch extends StatelessWidget {
  const _AlignedSwitch({
    required this.switchKey,
    required this.value,
    required this.label,
    required this.description,
    required this.onChange,
    this.enabled = true,
  });

  final Key switchKey;
  final bool value;
  final bool enabled;
  final String label;
  final String description;
  final ValueChanged<bool>? onChange;

  @override
  Widget build(BuildContext context) {
    final colors = SnapColors.of(context);
    final labelStyle = SnapType.body.copyWith(color: enabled ? colors.text : colors.label);
    final helpStyle = SnapType.caption.copyWith(color: colors.label);
    return Padding(
      padding: const EdgeInsets.only(bottom: SnapSpace.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled && onChange != null ? () => onChange!(!value) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                child: FSwitch(
                  key: switchKey,
                  value: value,
                  enabled: enabled,
                  semanticsLabel: '$label. $description',
                  onChange: enabled ? onChange : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: SnapSpace.s3),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: SnapSpace.s2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: labelStyle),
                  const SizedBox(height: 2),
                  Text(description, style: helpStyle),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _finishes(WidgetRef ref, Settings settings) {
  return Consumer(
    builder: (context, ref, _) {
      final owned = ref.watch(finishProvider).value?.map((row) => row.id).toSet() ?? const <String>{};
      return Column(
        children: [
          for (final finish in DialFinish.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  StageDial(
                    hours: 8,
                    stages: const [Stage.fed, Stage.early],
                    finish: finish,
                    headline: '',
                    center: '8:00',
                    onTap: _quiet,
                    size: 72,
                    arc: Color(finish.bead),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(finish.label, style: SnapType.body),
                        Text(
                          owned.contains(finish.id) ? 'Earned. Ready on the dial.' : 'Ready on the dial.',
                          style: SnapType.caption.copyWith(color: SnapColors.of(context).label),
                        ),
                      ],
                    ),
                  ),
                  FButton(
                    key: Key('finish-${finish.id}'),
                    variant: settings.dialFinish == finish.id ? .primary : .outline,
                    onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(dialFinish: finish.id)),
                    child: Text(settings.dialFinish == finish.id ? 'Using' : 'Use'),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

class RemindersPage extends ConsumerWidget {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(meHubProvider);
    final settings = ref.watch(settingsProvider);
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) => MePage(
        title: 'Reminders',
        children: [
          MeNotice(hub.notice),
          FSwitch(
            key: const Key('reminders-on'),
            value: settings.remindersOn,
            label: const Text('Eating window reminders'),
            onChange: hub.setReminders,
          ),
          FSwitch(
            value: settings.hydrationReminders,
            label: const Text('Gentle water reminders'),
            onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(hydrationReminders: v)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Window open, window close, and a reached fast can notify you. Suhoor and iftar use plain text when Ramadan is on. Water reminders stay off during Ramadan. ${PlatformGuidance.remindersHint}', style: SnapType.caption.copyWith(color: SnapColors.of(context).label, height: 1.35)),
          ),
          const SizedBox(height: 12),
          FSwitch(
            value: settings.quietHoursOn,
            label: const Text('Quiet hours'),
            description: Text(
              settings.quietHoursOn
                  ? 'Routine reminders wait outside ${meClock(settings.quietStartMinute)}–${meClock(settings.quietEndMinute)}. Suhoor and iftar still arrive.'
                  : 'Off. Reminders can arrive at any time.',
            ),
            onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(quietHoursOn: v)),
          ),
          if (settings.quietHoursOn) ...[
            const SizedBox(height: 8),
            Text('Starts ${meClock(settings.quietStartMinute)}', style: SnapType.body),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch(
                        (s) => s.copyWith(quietStartMinute: _shiftMinute(s.quietStartMinute, -30)),
                      ),
                  child: const Text('Start −30 m'),
                ),
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch(
                        (s) => s.copyWith(quietStartMinute: _shiftMinute(s.quietStartMinute, 30)),
                      ),
                  child: const Text('Start +30 m'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Ends ${meClock(settings.quietEndMinute)}', style: SnapType.body),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch(
                        (s) => s.copyWith(quietEndMinute: _shiftMinute(s.quietEndMinute, -30)),
                      ),
                  child: const Text('End −30 m'),
                ),
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch(
                        (s) => s.copyWith(quietEndMinute: _shiftMinute(s.quietEndMinute, 30)),
                      ),
                  child: const Text('End +30 m'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          FButton(key: const Key('notify-test'), variant: .outline, onPress: hub.testNotification, child: const Text('Send test notification')),
        ],
      ),
    );
  }
}

class GentlePage extends ConsumerWidget {
  const GentlePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return MePage(
      title: 'Gentle & Safety',
      children: [
        FSwitch(value: settings.gentle, label: const Text('Gentle mode'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(gentle: v))),
        FSwitch(
          value: settings.gentleSupport,
          label: const Text('Cap fasts at 14 hours'),
          onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(gentleSupport: v, customFastHours: v && s.customFastHours > 14 ? 14 : s.customFastHours)),
        ),
        FSwitch(value: settings.faith, label: const Text('Faith fasting'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(faith: v))),
        FSwitch(value: settings.pregnant, label: const Text('Pregnancy, fasting off'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(pregnant: v))),
        const SizedBox(height: 12),
        FButton(
          variant: .outline,
          onPress: () async {
            await ref.read(settingsProvider.notifier).patch((s) => s.copyWith(onboarded: false));
            if (context.mounted) context.go('/onboarding');
          },
          child: const Text('Re-run setup quiz'),
        ),
      ],
    );
  }
}

class DevicesPage extends ConsumerWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(meHubProvider);
    final settings = ref.watch(settingsProvider);
    final colors = SnapColors.of(context);
    return ListenableBuilder(
      listenable: hub,
      builder: (context, _) => RepaintBoundary(
        key: const Key('health-settings-shot'),
        child: MePage(
        title: 'Health & Wear OS',
        children: [
          MeNotice(hub.notice),
          Text(settings.healthSync ? PlatformGuidance.healthReady : PlatformGuidance.healthDisconnected, style: SnapType.body),
          if (!settings.gentle && settings.healthLastSyncMs > 0)
            Padding(
              padding: const EdgeInsets.only(top: SnapSpace.s2),
              child: Text('Last synced ${meClockMs(settings.healthLastSyncMs)}', style: SnapType.caption.copyWith(color: colors.label)),
            ),
          const SizedBox(height: SnapSpace.s4),
          const Text(HealthShareCopy.settingsIntro, style: SnapType.body),
          const SizedBox(height: SnapSpace.s2),
          Text(HealthShareCopy.fastBody, style: SnapType.caption.copyWith(color: colors.label)),
          const SizedBox(height: SnapSpace.s2),
          Text(HealthShareCopy.notAdvice, style: SnapType.caption.copyWith(color: colors.label)),
          const SizedBox(height: SnapSpace.s4),
          SizedBox(
            height: 48,
            child: FButton(
              key: const Key('health-connect'),
              variant: .outline,
              onPress: () async {
                final ready = await hub.openHealthConnect();
                if (!context.mounted || !ready) return;
                unawaited(context.push('/me/health-share'));
              },
              child: const Text('Connect'),
            ),
          ),
          const SizedBox(height: SnapSpace.s2),
          SizedBox(
            height: 48,
            child: FButton(
              key: const Key('health-review'),
              variant: .outline,
              onPress: () => context.push('/me/health-share'),
              child: const Text(HealthShareCopy.review),
            ),
          ),
          if (hub.healthCanInstall) ...[
            const SizedBox(height: SnapSpace.s2),
            SizedBox(
              height: 48,
              child: FButton(key: const Key('health-install'), variant: .outline, onPress: hub.installHealth, child: const Text(HealthShareCopy.install)),
            ),
          ],
          const SizedBox(height: SnapSpace.s2),
          SizedBox(
            height: 48,
            child: FButton(key: const Key('health-disconnect'), variant: .outline, onPress: hub.disconnectHealth, child: const Text('Disconnect')),
          ),
          const SizedBox(height: SnapSpace.s2),
          SizedBox(
            height: 48,
            child: FButton(key: const Key('health-sync'), onPress: hub.syncHealth, child: const Text('Sync now')),
          ),
          const SizedBox(height: SnapSpace.s2),
          Text(HealthShareCopy.deleteHint, style: SnapType.caption.copyWith(color: colors.label)),
          const SizedBox(height: SnapSpace.s2),
          SizedBox(
            height: 48,
            child: FButton(key: const Key('health-delete'), variant: .outline, onPress: hub.deleteSharedHealth, child: const Text(HealthShareCopy.deleteData)),
          ),
          const SizedBox(height: SnapSpace.s4),
          Text(hub.wear.label, style: SnapType.body),
          if (settings.wearLastSyncMs > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Last synced ${meClockMs(settings.wearLastSyncMs)}', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
            ),
          const SizedBox(height: 8),
          FButton(key: const Key('wear-sync'), variant: .outline, onPress: hub.syncWear, child: const Text('Sync watch now')),
        ],
        ),
      ),
    );
  }
}

class CreditsPage extends StatelessWidget {
  const CreditsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MePage(
      title: 'About & Credits',
      children: [
        const Text('SnapFast ${AppRelease.label}', style: SnapType.body),
        const SizedBox(height: 8),
        Text('Inter is included with Forui under the SIL Open Font License.', style: TextStyle(color: SnapColors.of(context).label, fontSize: 12)),
        for (final entry in packageLicenses.entries)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('${entry.key} · ${entry.value}', style: const TextStyle(fontSize: 12)),
          ),
      ],
    );
  }
}

void _quiet() {}

Widget _swatch(Color color) {
  return Container(width: 22, height: 22, decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: const Color(0xFF8B97A6))));
}

String _countryName(String code) => switch (code) {
      'AE' => 'United Arab Emirates',
      'SA' => 'Saudi Arabia',
      'US' => 'United States',
      'GB' => 'United Kingdom',
      'DE' => 'Germany',
      'FR' => 'France',
      'ES' => 'Spain',
      'BR' => 'Brazil',
      'MX' => 'Mexico',
      'TR' => 'Turkey',
      'ID' => 'Indonesia',
      'IN' => 'India',
      'JP' => 'Japan',
      'PK' => 'Pakistan',
      'EG' => 'Egypt',
      'CN' => 'China',
      'MY' => 'Malaysia',
      'RU' => 'Russia',
      _ => code,
    };

class _CitySearch extends ConsumerStatefulWidget {
  const _CitySearch({required this.current});

  final String current;

  @override
  ConsumerState<_CitySearch> createState() => _CitySearchState();
}

class _CitySearchState extends ConsumerState<_CitySearch> {
  final query = TextEditingController();

  @override
  void initState() {
    super.initState();
    query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final needle = query.text.trim().toLowerCase();
    final cities = City.all.where((city) => needle.isEmpty || city.id.toLowerCase().contains(needle)).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FTextField(control: .managed(controller: query), label: const Text('Search cities')),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            children: [
              for (final city in cities)
                TapTarget(
                  onTap: () {
                    ref.read(settingsProvider.notifier).patch((s) => s.copyWith(cityId: city.id));
                    Navigator.of(context).pop();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(city.id, style: SnapType.body.copyWith(color: city.id == widget.current ? SnapPalette.of(context).fasting : null)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProBenefit extends StatelessWidget {
  const _ProBenefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final accent = SnapPalette.of(context).fasting;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: SnapIcon.row, color: accent),
          const SizedBox(width: SnapSpace.s3),
          Expanded(child: Text(text, style: SnapType.body)),
        ],
      ),
    );
  }
}
