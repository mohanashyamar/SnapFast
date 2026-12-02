import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:path_provider/path_provider.dart';

import '../config.dart';
import '../credits.dart';
import '../data/db.dart';
import '../data/settings.dart';
import '../domain/backup.dart';
import '../domain/cuisine.dart';
import '../domain/export.dart';
import '../domain/fasting.dart';
import '../domain/prayer.dart';
import '../state/providers.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import '../widgets/chrome.dart';

class MeScreen extends ConsumerStatefulWidget {
  const MeScreen({super.key});

  @override
  ConsumerState<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends ConsumerState<MeScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final backupPassword = TextEditingController();
  String? notice;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    backupPassword.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final account = ref.watch(accountProvider);
    return FScaffold(
      header: const FHeader(title: Text('Me')),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _group('Faith and Gentle', [
            FSwitch(value: settings.gentle, label: const Text('Gentle mode'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(gentle: v))),
            FSwitch(value: settings.gentleSupport, label: const Text('Cap fasts at 14 hours'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(gentleSupport: v, customFastHours: v && s.customFastHours > 14 ? 14 : s.customFastHours))),
            FSwitch(value: settings.faith, label: const Text('Faith fasting'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(faith: v))),
            FSwitch(value: settings.pregnant, label: const Text('Pregnancy, fasting off'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(pregnant: v))),
          ]),
          const SizedBox(height: 12),
          _group('Appearance', [
            Wrap(
              spacing: 8,
              children: [
                for (final mode in ['dark', 'light', 'system'])
                  FButton(
                    key: Key('theme-$mode'),
                    variant: settings.theme == mode ? .primary : .outline,
                    onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(theme: mode)),
                    child: Text(mode),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final id in SnapPalettes.ids)
                  FButton(
                    key: Key('palette-$id'),
                    variant: settings.palette == id ? .primary : .outline,
                    onPress: SnapPalettes.resolve(id, dark: true).premium && !settings.premium
                        ? null
                        : () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(palette: id)),
                    child: Text(SnapPalettes.resolve(id, dark: true).label),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Indigo, Lavender, and Ocean unlock with the premium preview. Surfaces stay the same.', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 12),
          _group('Food and places', [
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
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final pref in const ['vegetarian', 'vegan', 'halal', 'no_pork', 'no_beef', 'jain'])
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
          ]),
          const SizedBox(height: 12),
          _group('Protocol and eating window', [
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
                    child: Text(protocol.label),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: (s.eatingStartMinute - 60 + 1440) % 1440)),
                  child: const Text('-1 h'),
                ),
                const SizedBox(width: 8),
                Text('Window starts ${_clock(settings.eatingStartMinute)}', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                const SizedBox(width: 8),
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(eatingStartMinute: (s.eatingStartMinute + 60) % 1440)),
                  child: const Text('+1 h'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget - 250).clamp(250, 5000))),
                  child: const Text('Goal −'),
                ),
                const SizedBox(width: 8),
                Text(settings.hideNumbers ? 'Water goal' : '${settings.waterTarget} ml', style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                const SizedBox(width: 8),
                FButton(
                  variant: .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(waterTarget: (s.waterTarget + 250).clamp(250, 5000))),
                  child: const Text('Goal +'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('Faith fasting times', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
            Wrap(
              spacing: 8,
              children: [
                for (final mode in ['auto', 'on', 'off'])
                  FButton(
                    variant: settings.ramadanMode == mode ? .primary : .outline,
                    onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(ramadanMode: mode)),
                    child: Text(mode),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            FButton(
              variant: .outline,
              onPress: () {
                final cities = City.all;
                final i = cities.indexWhere((c) => c.id == settings.cityId);
                final next = cities[(i + 1) % cities.length];
                ref.read(settingsProvider.notifier).patch((s) => s.copyWith(cityId: next.id));
              },
              child: Text(settings.cityId),
            ),
          ]),
          const SizedBox(height: 12),
          _group('Account and encrypted backup', [
            FSwitch(value: settings.visionConsent, label: const Text('Allow meal photo analysis'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(visionConsent: v))),
            FSwitch(
              value: settings.premium,
              label: const Text('Premium preview'),
              description: const Text('Staging only. Unlocks 30-day charts. No charge and no ads.'),
              onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(premium: v)),
            ),
            Text(account.configured ? 'Firebase is configured for this build.' : 'Account stays signed out until Firebase is configured for this build.', style: const TextStyle(fontSize: 14)),
            if (account.configured) ...[
              const SizedBox(height: 8),
              FTextField(control: .managed(controller: email), label: const Text('Email'), keyboardType: TextInputType.emailAddress),
              const SizedBox(height: 8),
              FTextField(control: .managed(controller: password), label: const Text('Password'), obscureText: true),
              const SizedBox(height: 8),
              FButton(onPress: () => _run(() => account.signInEmail(email.text, password.text)), child: const Text('Email sign in')),
              const SizedBox(height: 8),
              FButton(
                variant: .outline,
                onPress: AppConfig.googleWebClientId.isEmpty ? null : () => _run(account.signInGoogle),
                child: const Text('Google'),
              ),
              const SizedBox(height: 8),
              FButton(variant: .ghost, onPress: () => _run(account.signInAnonymous), child: const Text('Anonymous id for scans')),
              const SizedBox(height: 8),
              FButton(variant: .ghost, onPress: () => _run(account.signOut), child: const Text('Sign out')),
            ],
            const SizedBox(height: 12),
            const Text('Password of at least 8 characters. Photos and keys stay on this phone. Anonymous accounts cannot write a backup.', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
            const SizedBox(height: 8),
            FTextField(control: .managed(controller: backupPassword), label: const Text('Backup password'), obscureText: true),
            const SizedBox(height: 8),
            FButton(key: const Key('backup-upload'), variant: .outline, onPress: _upload, child: const Text('Back up')),
            const SizedBox(height: 8),
            FButton(key: const Key('backup-restore'), variant: .outline, onPress: _download, child: const Text('Restore')),
            const SizedBox(height: 8),
            FButton(key: const Key('export-local'), variant: .outline, onPress: _exportLocal, child: const Text('Save JSON and CSV')),
            if (notice != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(notice!)),
          ]),
          const SizedBox(height: 12),
          _group('Credits', [
            const Text('Inter is included with Forui under the SIL Open Font License.', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
            for (final entry in packageLicenses.entries)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${entry.key} · ${entry.value}', style: const TextStyle(fontSize: 12)),
              ),
          ]),
        ],
      ),
    );
  }

  Widget _group(String title, List<Widget> children) {
    return HairlineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MicroLabel(title),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  String _clock(int minute) {
    final h = (minute ~/ 60) % 24;
    final m = minute % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
      setState(() => notice = 'Done');
    } catch (e) {
      setState(() => notice = 'Could not complete that.');
    }
  }

  Future<void> _exportLocal() async {
    try {
      final db = ref.read(dbProvider);
      final meals = await db.allMeals();
      final fasts = await db.allFasts();
      final water = await db.allWater();
      final weights = await db.allWeights();
      final dir = await getApplicationDocumentsDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await File('${dir.path}/snapfast-$stamp.json').writeAsString(LocalExport.bundle(
        meals: meals,
        fasts: fasts,
        water: water,
        weights: weights,
        prefs: ref.read(settingsProvider).toJson(),
      ));
      await File('${dir.path}/snapfast-meals-$stamp.csv').writeAsString(LocalExport.mealsCsv(meals));
      await File('${dir.path}/snapfast-fasts-$stamp.csv').writeAsString(LocalExport.fastsCsv(fasts));
      if (mounted) setState(() => notice = 'Saved JSON and CSV in the app documents folder.');
    } catch (_) {
      if (mounted) setState(() => notice = 'Could not save the export.');
    }
  }

  Future<void> _upload() async {
    final account = ref.read(accountProvider);
    if (!account.configured) {
      setState(() => notice = 'This build has no Firebase project.');
      return;
    }
    if (!account.canBackup) {
      setState(() => notice = 'Sign in with email or Google before backup.');
      return;
    }
    if (backupPassword.text.length < 8) {
      setState(() => notice = 'Use a password of at least 8 characters.');
      return;
    }
    try {
      final bytes = await _export();
      final sealed = BackupCrypto.encrypt(utf8.decode(bytes), backupPassword.text);
      await ref.read(accountProvider).upload(sealed);
      setState(() => notice = 'Backup saved.');
    } catch (e) {
      setState(() => notice = 'Backup did not upload.');
    }
  }

  Future<void> _download() async {
    final account = ref.read(accountProvider);
    if (!account.configured) {
      setState(() => notice = 'This build has no Firebase project.');
      return;
    }
    if (!account.canBackup) {
      setState(() => notice = 'Sign in with email or Google before restore.');
      return;
    }
    if (backupPassword.text.length < 8) {
      setState(() => notice = 'Use a password of at least 8 characters.');
      return;
    }
    try {
      final sealed = await ref.read(accountProvider).download();
      final plain = BackupCrypto.decrypt(sealed, backupPassword.text);
      await _import(plain);
      setState(() => notice = 'Backup restored.');
    } catch (e) {
      setState(() => notice = 'Restore did not change anything.');
    }
  }

  Future<Uint8List> _export() async {
    final db = ref.read(dbProvider);
    final settings = ref.read(settingsProvider);
    final doc = BackupDocument(
      meals: [
        for (final m in await db.allMeals())
          {'t': m.timestamp, 'name': m.name, 'kcal': m.calories, 'p': m.proteinG, 'c': m.carbsG, 'f': m.fatG, 'inWindow': m.withinWindow, 'src': m.source, 'items': m.itemsJson},
      ],
      fasts: [
        for (final f in await db.allFasts())
          {'start': f.startMs, 'end': f.endMs, 'target': f.targetHours, 'protocol': f.protocolId},
      ],
      water: [
        for (final w in await db.allWater()) {'t': w.timestamp, 'ml': w.ml},
      ],
      weights: [
        for (final w in await db.allWeights()) {'t': w.timestamp, 'kg': w.kg, 'src': w.source},
      ],
      prefs: settings.toJson(),
    );
    return Uint8List.fromList(utf8.encode(doc.toJson()));
  }

  Future<void> _import(String raw) async {
    final doc = BackupDocument.fromJson(raw);
    final db = ref.read(dbProvider);
    await db.restoreMeals([
      for (final m in doc.meals)
        MealRowsCompanion.insert(
          timestamp: (m['t'] as num).toInt(),
          name: m['name'] as String? ?? 'Meal',
          calories: (m['kcal'] as num?)?.toInt() ?? 0,
          proteinG: (m['p'] as num?)?.toDouble() ?? 0,
          carbsG: (m['c'] as num?)?.toDouble() ?? 0,
          fatG: (m['f'] as num?)?.toDouble() ?? 0,
          withinWindow: Value((m['inWindow'] as bool?) ?? true),
          source: Value(m['src'] as String? ?? 'restore'),
          itemsJson: Value(m['items'] as String? ?? ''),
        ),
    ]);
    await db.restoreFasts([
      for (final f in doc.fasts)
        FastRowsCompanion.insert(
          startMs: (f['start'] as num).toInt(),
          endMs: Value((f['end'] as num?)?.toInt()),
          targetHours: (f['target'] as num?)?.toInt() ?? 16,
          protocolId: f['protocol'] as String? ?? '16:8',
        ),
    ]);
    final prefs = doc.prefs;
    if (prefs.isNotEmpty) {
      final current = ref.read(settingsProvider);
      await ref.read(settingsProvider.notifier).update(Settings.fromJson({...current.toJson(), ...prefs}));
    }
  }
}
