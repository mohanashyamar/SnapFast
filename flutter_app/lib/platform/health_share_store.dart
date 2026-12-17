import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'health_share.dart';

abstract class HealthShareStore {
  Future<HealthShareChoice> load();
  Future<void> save(HealthShareChoice choice);
  Future<Map<String, String>> ledger();
  Future<void> remember(String clientId, String fingerprint);
  Future<void> forget(String clientId);
  Future<void> forgetLedger();
}

class MemoryHealthShareStore implements HealthShareStore {
  HealthShareChoice choice = HealthShareChoice.standard;
  final Map<String, String> ledgerMap = {};

  @override
  Future<HealthShareChoice> load() async => choice;

  @override
  Future<void> save(HealthShareChoice choice) async => this.choice = choice;

  @override
  Future<Map<String, String>> ledger() async => Map<String, String>.from(ledgerMap);

  @override
  Future<void> remember(String clientId, String fingerprint) async => ledgerMap[clientId] = fingerprint;

  @override
  Future<void> forget(String clientId) async => ledgerMap.remove(clientId);

  @override
  Future<void> forgetLedger() async => ledgerMap.clear();
}

class PrefsHealthShareStore implements HealthShareStore {
  PrefsHealthShareStore(this.prefs);

  final SharedPreferences prefs;
  static const _choiceKey = 'snapfast.health.choice';
  static const _ledgerKey = 'snapfast.health.ledger';

  @override
  Future<HealthShareChoice> load() async {
    final raw = prefs.getString(_choiceKey);
    if (raw == null || raw.isEmpty) return HealthShareChoice.standard;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return HealthShareChoice.standard;
    return HealthShareChoice.fromJson(decoded.map((key, value) => MapEntry(key.toString(), value)));
  }

  @override
  Future<void> save(HealthShareChoice choice) async {
    await prefs.setString(_choiceKey, jsonEncode(choice.toJson()));
  }

  @override
  Future<Map<String, String>> ledger() async {
    final raw = prefs.getString(_ledgerKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    return decoded.map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<void> _writeLedger(Map<String, String> ledger) async {
    await prefs.setString(_ledgerKey, jsonEncode(ledger));
  }

  @override
  Future<void> remember(String clientId, String fingerprint) async {
    final next = await ledger();
    next[clientId] = fingerprint;
    await _writeLedger(next);
  }

  @override
  Future<void> forget(String clientId) async {
    final next = await ledger();
    next.remove(clientId);
    await _writeLedger(next);
  }

  @override
  Future<void> forgetLedger() async {
    await prefs.remove(_ledgerKey);
  }
}

final healthShareStoreProvider = Provider<HealthShareStore>((ref) => MemoryHealthShareStore());
