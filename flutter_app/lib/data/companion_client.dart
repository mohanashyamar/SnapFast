import 'package:cloud_functions/cloud_functions.dart';

import '../domain/companion.dart';

/// Calls the companion function with the question only.
/// A missing sign-in or a network failure returns null so the screen can fall back.
class CallableCompanionCloud implements CompanionCloud {
  CallableCompanionCloud({this.uid, this.invoke});

  final String? Function()? uid;
  final Future<Map<String, Object?>?> Function(String name, Map<String, Object?> body)? invoke;
  var calls = 0;
  Map<String, Object?>? lastBody;

  @override
  Future<CompanionCloudResult?> ask(String text) async {
    final current = uid?.call();
    if (current == null || current.isEmpty) return null;
    final body = CompanionRequest.body(text);
    lastBody = body;
    calls += 1;
    try {
      final raw = invoke != null ? await invoke!('companion', body) : await _call('companion', body);
      return _result(raw);
    } catch (_) {
      return CompanionCloudResult.offline;
    }
  }

  Future<Map<String, Object?>?> _call(String name, Map<String, Object?> body) async {
    final response = await FirebaseFunctions.instance.httpsCallable(name).call<Object?>(body);
    final data = response.data;
    if (data is Map<dynamic, dynamic>) {
      final out = <String, Object?>{};
      for (final entry in data.entries) {
        out[entry.key.toString()] = entry.value as Object?;
      }
      return out;
    }
    return null;
  }

  static CompanionCloudResult _result(Map<String, Object?>? raw) {
    if (raw == null) return CompanionCloudResult.offline;
    final topic = raw['topic'];
    final answer = raw['answer'];
    final suggestion = raw['suggestion'];
    String? protocol;
    if (suggestion is Map<dynamic, dynamic> && suggestion['protocolId'] is String) {
      protocol = suggestion['protocolId'] as String;
    }
    return CompanionCloudResult(
      answer: answer is String ? answer : null,
      topic: topic is String ? topic : null,
      suggestion: protocol,
      unavailable: topic == 'unavailable' || answer == null && topic != 'deleted',
      quota: topic == 'quota',
      deleted: topic == 'deleted',
    );
  }
}

class ScriptedCompanionCloud implements CompanionCloud {
  ScriptedCompanionCloud(this.next);

  CompanionCloudResult? next;
  var calls = 0;
  String? lastText;

  @override
  Future<CompanionCloudResult?> ask(String text) async {
    calls += 1;
    lastText = text;
    return next;
  }
}
