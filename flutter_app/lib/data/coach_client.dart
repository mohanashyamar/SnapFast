import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../debug_log.dart';
import 'account.dart';
import 'vision_client.dart';

class CoachResult {
  const CoachResult({required this.text, required this.status, this.support = false});

  final String text;
  final String status;
  final bool support;

  static const offline = CoachResult(text: '', status: 'offline');
  static const failed = CoachResult(text: '', status: 'error');
  static const capped = CoachResult(text: '', status: 'cap');
  static const limited = CoachResult(text: '', status: 'rate');
  static const unavailable = CoachResult(text: '', status: 'unavailable');
}

abstract class CoachGateway {
  Future<CoachResult> ask({
    required String text,
    required String? context,
    required bool gentle,
    required bool faith,
  });
}

class MemoryCoachGateway implements CoachGateway {
  MemoryCoachGateway({this.next = 'A quiet window is enough.'});

  String next;
  var calls = 0;
  var offline = false;
  var fail = false;
  String? lastText;
  String? lastContext;
  Completer<void>? gate;

  @override
  Future<CoachResult> ask({
    required String text,
    required String? context,
    required bool gentle,
    required bool faith,
  }) async {
    calls += 1;
    lastText = text;
    lastContext = context;
    final pending = gate;
    if (pending != null) await pending.future;
    if (offline) return CoachResult.offline;
    if (fail) return CoachResult.failed;
    return CoachResult(text: next, status: 'ok');
  }
}

class ProxyCoachGateway implements CoachGateway {
  ProxyCoachGateway({
    http.Client? httpClient,
    String? url,
    this.account,
    this.headers = const VisionHeaders(),
    this.online = true,
    this.timeout = const Duration(seconds: 30),
  })  : _http = httpClient ?? http.Client(),
        url = url ?? AppConfig.nutritionUrl;

  final http.Client _http;
  final String url;
  final AccountService? account;
  final VisionHeaders headers;
  final bool online;
  final Duration timeout;

  @override
  Future<CoachResult> ask({
    required String text,
    required String? context,
    required bool gentle,
    required bool faith,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return CoachResult.failed;
    if (!online) return CoachResult.offline;
    if (!url.startsWith('https://')) return CoachResult.failed;
    final base = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    final sent = headersOrAccount();
    final auth = await sent;
    final body = <String, Object?>{
      'text': trimmed.length > 800 ? trimmed.substring(0, 800) : trimmed,
      'gentle': gentle,
      'faith': faith,
      if (context != null && context.isNotEmpty) 'context': context,
    };
    try {
      final res = await _http
          .post(Uri.parse('$base/coach'), headers: auth.toMap(), body: jsonEncode(body))
          .timeout(timeout);
      if (res.statusCode == 401 || res.statusCode == 403 || res.statusCode == 503) return CoachResult.unavailable;
      if (res.statusCode == 429) {
        final code = _error(res.body);
        return code == 'coach_cap' ? CoachResult.capped : CoachResult.limited;
      }
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is! Map) return CoachResult.failed;
        final reply = decoded['text'];
        if (reply is! String || reply.trim().isEmpty) return CoachResult.failed;
        return CoachResult(text: reply.trim(), status: 'ok', support: decoded['support'] == true);
      }
    } on SocketException {
      return CoachResult.offline;
    } on http.ClientException {
      return CoachResult.offline;
    } on TimeoutException {
      return CoachResult.failed;
    } catch (error) {
      debugNote('coach', error);
    }
    return CoachResult.failed;
  }

  Future<VisionHeaders> headersOrAccount() {
    final service = account;
    if (service == null) return Future<VisionHeaders>.value(headers);
    return service.visionHeaders(allowAnonymous: true);
  }

  static String _error(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['error'] is String) return decoded['error'] as String;
    } catch (error) {
      debugNote('coach status', error);
    }
    return '';
  }
}
