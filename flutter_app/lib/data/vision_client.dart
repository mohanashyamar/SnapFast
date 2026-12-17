import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../domain/cuisine.dart';
import '../debug_log.dart';
import '../domain/label_food.dart';
import '../domain/vision.dart';

class VisionHeaders {
  const VisionHeaders({this.appCheck = '', this.bearer = '', this.uid = '', this.proxyKey = ''});
  final String appCheck;
  final String bearer;
  final String uid;
  final String proxyKey;

  Map<String, String> toMap() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (appCheck.isNotEmpty) 'X-Firebase-AppCheck': appCheck,
        if (bearer.isNotEmpty) 'Authorization': 'Bearer $bearer',
        if (uid.isNotEmpty) 'X-SnapFast-Uid': uid,
        if (proxyKey.isNotEmpty) 'X-SnapFast-Key': proxyKey,
      };
}

class VisionClient {
  VisionClient({http.Client? httpClient, String? url, this.headers = const VisionHeaders(), this.online = true, this.timeout = const Duration(seconds: 30)})
      : _http = httpClient ?? http.Client(),
        url = url ?? AppConfig.nutritionUrl;

  final http.Client _http;
  final String url;
  final VisionHeaders headers;
  final bool online;
  final Duration timeout;

  Future<MealEstimate> analyzeJpeg(
    Uint8List jpeg, {
    String? hint,
    String? cuisine,
    CuisineDb? dishes,
  }) async {
    if (!online) return MealEstimate.problem('offline', 'grok');
    if (!url.startsWith('https://')) return MealEstimate.problem('unavailable', 'grok');
    final trimmed = (hint ?? '').trim();
    final body = jsonEncode({
      'provider': 'grok',
      'image_base64': base64Encode(jpeg),
      'mime_type': 'image/jpeg',
      'hint': trimmed.length > 200 ? trimmed.substring(0, 200) : trimmed,
      'cuisine': cuisine,
    });
    Object? lastError;
    int? lastStatus;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await _http
            .post(Uri.parse(url), headers: headers.toMap(), body: body)
            .timeout(timeout);
        if (res.statusCode == 429) {
          final kind = _errorField(res.body);
          return MealEstimate.problem(kind == 'rate_limited' ? 'rate' : 'quota', 'grok');
        }
        if (res.statusCode >= 200 && res.statusCode < 300) {
          return VisionMealParser.parse(res.body, dishes: dishes, cuisine: cuisine);
        }
        lastStatus = res.statusCode;
        lastError = null;
        if (!_retryStatus(res.statusCode) || attempt == 1) break;
      } on TimeoutException catch (e) {
        lastError = e;
        if (attempt == 1) break;
      } on SocketException {
        return MealEstimate.problem('offline', 'grok');
      } catch (e) {
        lastError = e;
        break;
      }
    }
    if (lastError is TimeoutException) return MealEstimate.problem('timeout', 'grok');
    final code = lastStatus;
    if (code == 401 || code == 403 || code == 503) return MealEstimate.problem('unavailable', 'grok');
    return MealEstimate.problem('failed', 'grok');
  }

  /// A typed or spoken description. The same proxy, without a photo.
  Future<MealEstimate> describe(String text, {CuisineDb? dishes, String? cuisine}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return MealEstimate.problem('failed', 'text');
    if (!online) return MealEstimate.problem('offline', 'text');
    if (!url.startsWith('https://')) return MealEstimate.problem('unavailable', 'text');
    final body = jsonEncode({
      'provider': 'grok',
      'kind': 'meal_text',
      'text': trimmed.length > 400 ? trimmed.substring(0, 400) : trimmed,
      'cuisine': cuisine,
    });
    try {
      final res = await _http.post(Uri.parse(url), headers: headers.toMap(), body: body).timeout(timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return VisionMealParser.parse(res.body, dishes: dishes, cuisine: cuisine, source: 'text');
      }
      if (res.statusCode == 429) return MealEstimate.problem('quota', 'text');
      if (res.statusCode == 401 || res.statusCode == 403 || res.statusCode == 503) return MealEstimate.problem('unavailable', 'text');
    } on SocketException {
      return MealEstimate.problem('offline', 'text');
    } on TimeoutException {
      return MealEstimate.problem('timeout', 'text');
    } catch (error) {
      debugNote('describe meal', error);
    }
    return MealEstimate.problem('failed', 'text');
  }

  /// A nutrition-label photo. Null means the numbers were not readable.
  Future<LabelFood?> readLabel(Uint8List jpeg) async {
    if (!online || !url.startsWith('https://')) return null;
    final body = jsonEncode({
      'provider': 'grok',
      'kind': 'nutrition_label',
      'image_base64': base64Encode(jpeg),
      'mime_type': 'image/jpeg',
    });
    try {
      final res = await _http.post(Uri.parse(url), headers: headers.toMap(), body: body).timeout(timeout);
      if (res.statusCode == 401 || res.statusCode == 403 || res.statusCode == 503) return null;
      if (res.statusCode >= 200 && res.statusCode < 300) return LabelFood.parse(res.body);
    } catch (error) {
      debugNote('label scan', error);
    }
    return null;
  }

  static bool _retryStatus(int code) => code >= 500 && code <= 599;

  static String _errorField(String body) {
    try {
      final o = jsonDecode(body);
      if (o is Map && o['error'] is String) return o['error'] as String;
    } catch (error) {
      debugNote('vision error field', error);
    }
    return '';
  }
}
