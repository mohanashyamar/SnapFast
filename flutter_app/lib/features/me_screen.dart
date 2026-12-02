import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../config.dart';
import '../credits.dart';
import '../data/db.dart';
import '../data/settings.dart';
import '../domain/backup.dart';
import '../domain/fasting.dart';
import '../domain/prayer.dart';
import '../state/providers.dart';
import '../theme/tokens.dart';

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
          FSwitch(value: settings.gentle, label: const Text('Gentle mode'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(gentle: v))),
          FSwitch(value: settings.gentleSupport, label: const Text('Cap fasts at 14 hours'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(gentleSupport: v, customFastHours: v && s.customFastHours > 14 ? 14 : s.customFastHours))),
          FSwitch(value: settings.faith, label: const Text('Faith fasting'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(faith: v))),
          FSwitch(value: settings.pregnant, label: const Text('Pregnancy, fasting off'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(pregnant: v))),
          FSwitch(value: settings.visionConsent, label: const Text('Allow meal photo analysis'), onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(visionConsent: v))),
          FSwitch(
            value: settings.premium,
            label: const Text('Premium preview'),
            description: const Text('Staging only. Unlocks 30-day charts. No charge and no ads.'),
            onChange: (v) => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(premium: v)),
          ),
          const SizedBox(height: 12),
          const Text('Theme', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          Wrap(
            spacing: 8,
            children: [
              for (final mode in ['dark', 'light', 'system'])
                FButton(
                  variant: settings.theme == mode ? .primary : .outline,
                  onPress: () => ref.read(settingsProvider.notifier).patch((s) => s.copyWith(theme: mode)),
                  child: Text(mode),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Protocol', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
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
          const SizedBox(height: 12),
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
          const SizedBox(height: 20),
          Text(account.configured ? 'Account' : 'Account stays signed out until Firebase is configured for this build.', style: const TextStyle(fontSize: 15)),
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
          const SizedBox(height: 16),
          const Text('Encrypted backup', style: TextStyle(fontSize: 15)),
          const SizedBox(height: 8),
          const Text('Password of at least 8 characters. Photos and keys stay on this phone. Anonymous accounts cannot write a backup.', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          const SizedBox(height: 8),
          FTextField(control: .managed(controller: backupPassword), label: const Text('Backup password'), obscureText: true),
          const SizedBox(height: 8),
          FButton(variant: .outline, onPress: _upload, child: const Text('Back up')),
          const SizedBox(height: 8),
          FButton(variant: .outline, onPress: _download, child: const Text('Restore')),
          if (notice != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(notice!)),
          const SizedBox(height: 24),
          const Text('Credits & licences', style: TextStyle(fontSize: 15)),
          const SizedBox(height: 8),
          const Text('Inter is included with Forui under the SIL Open Font License.', style: TextStyle(color: SnapTokens.label, fontSize: 12)),
          for (final entry in packageLicenses.entries)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('${entry.key} · ${entry.value}', style: const TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }

  Future<void> _run(Future<Object?> Function() action) async {
    try {
      await action();
      setState(() => notice = 'Done');
    } catch (e) {
      setState(() => notice = 'Could not complete that.');
    }
  }

  Future<void> _upload() async {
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
