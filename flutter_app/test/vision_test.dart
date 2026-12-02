import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:snapfast/data/vision_client.dart';
import 'package:snapfast/domain/cuisine.dart';
import 'package:snapfast/domain/vision.dart';

void main() {
  const eight = '''
{"is_food":true,"confidence":0.8,"needs_user_review":false,"items":[
 {"name":"One","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Two","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Three","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Four","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Five","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Six","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Seven","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Eight","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1},
 {"name":"Nine","grams":10,"calories":10,"protein_g":1,"carbs_g":1,"fat_g":1}
]}''';

  test('keeps at most 8 items', () {
    final est = VisionMealParser.parse(eight);
    expect(est.items, hasLength(8));
    expect(est.items.last.name, 'Eight');
    expect(est.canLog, isTrue);
    expect(ScanAccounting.countsTowardQuota(est), isTrue);
  });

  test('a non-food photo rejects and does not spend a scan', () {
    final est = VisionMealParser.parse('{"is_food":false,"confidence":0.9,"reject_reason":"a shoe","items":[{"name":"Shoe","grams":100,"calories":1,"protein_g":0,"carbs_g":0,"fat_g":0}]}');
    expect(est.isFood, isFalse);
    expect(est.items, isEmpty);
    expect(est.canLog, isFalse);
    expect(est.status, MealVisionStatus.reject);
    expect(ScanAccounting.countsTowardQuota(est), isFalse);
  });

  test('drops the silent mixed-meal fallback', () {
    const raw = '{"is_food":true,"confidence":0.7,"items":[{"name":"Mixed meal","grams":350,"calories":500,"protein_g":25,"carbs_g":55,"fat_g":18}]}';
    final est = VisionMealParser.parse(raw);
    expect(est.isFood, isFalse);
    expect(est.items, isEmpty);
    expect(ScanAccounting.countsTowardQuota(est), isFalse);
  });

  test('unknown macros stay unlogged and model macros are kept unless the English name matches', () {
    final unknown = VisionMealParser.parse('{"is_food":true,"confidence":0.8,"items":[{"name":"Soup","grams":200,"calories":-1,"protein_g":1,"carbs_g":1,"fat_g":1}]}');
    expect(unknown.canLog, isFalse);
    expect(unknown.needsUserReview, isTrue);

    final dishes = CuisineDb([
      const Dish(cuisine: 'gulf', key: 'dates', english: 'Dates', grams: 24, kcal: 66, p: 0.4, c: 18, f: 0),
    ]);
    final matched = VisionMealParser.parse(
      '{"is_food":true,"confidence":0.9,"items":[{"name":"Dates (Medjool)","grams":48,"calories":999,"protein_g":9,"carbs_g":9,"fat_g":9}]}',
      dishes: dishes,
      cuisine: 'gulf',
    );
    expect(matched.items.single.kcal, 132);
    expect(matched.items.single.name, 'Dates');
    expect(matched.source, contains('+db'));
  });

  test('retries once on 500 and a timeout, and quota is not a success', () async {
    var calls = 0;
    final client = VisionClient(
      url: 'https://example.test/vision',
      httpClient: MockClient((request) async {
        calls++;
        expect(request.headers['Content-Type'], 'application/json');
        expect(jsonDecode(request.body)['provider'], 'grok');
        if (calls == 1) return http.Response('no', 500);
        return http.Response(eight, 200);
      }),
    );
    final est = await client.analyzeJpeg(Uint8List.fromList([1, 2, 3]));
    expect(calls, 2);
    expect(est.items, hasLength(8));

    final quota = VisionClient(
      url: 'https://example.test/vision',
      httpClient: MockClient((request) async => http.Response('{"error":"quota"}', 429)),
    );
    final blocked = await quota.analyzeJpeg(Uint8List.fromList([1]));
    expect(blocked.errorCode, 'quota');
    expect(ScanAccounting.countsTowardQuota(blocked), isFalse);

    var timeouts = 0;
    final slow = VisionClient(
      url: 'https://example.test/vision',
      httpClient: MockClient((request) async {
        timeouts++;
        if (timeouts == 1) throw Exception('timeout');
        return http.Response(eight, 200);
      }),
    );
    // A generic exception is not retried. A TimeoutException is.
    expect((await slow.analyzeJpeg(Uint8List.fromList([1]))).errorCode, 'failed');
    expect(timeouts, 1);
  });

  test('sends the Firebase identity the vision worker reads', () async {
    final client = VisionClient(
      url: 'https://example.test/vision',
      headers: const VisionHeaders(appCheck: 'app-check-token-value', bearer: 'id-token', uid: 'user-12345678'),
      httpClient: MockClient((request) async {
        expect(request.headers['X-Firebase-AppCheck'], 'app-check-token-value');
        expect(request.headers['Authorization'], 'Bearer id-token');
        expect(request.headers['X-SnapFast-Uid'], 'user-12345678');
        return http.Response(eight, 200);
      }),
    );
    final est = await client.analyzeJpeg(Uint8List.fromList([1, 2, 3]));
    expect(est.items, isNotEmpty);
  });

  test('one timeout is retried', () async {
    var calls = 0;
    final client = VisionClient(
      url: 'https://example.test/vision',
      timeout: const Duration(milliseconds: 40),
      httpClient: MockClient((request) async {
        calls++;
        if (calls == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 80));
        }
        return http.Response(eight, 200);
      }),
    );
    final est = await client.analyzeJpeg(Uint8List.fromList([1]));
    expect(calls, 2);
    expect(est.items, hasLength(8));
  });

  test('added oil stays at none until chosen', () {
    expect(AddedFat.beforeChoice, FatAnswer.none);
    expect(AddedFat.grams('rice', FatAnswer.none, 1), 0);
    final est = MealEstimate(
      items: const [MealItem(name: 'Rice', grams: 100, kcal: 130, p: 3, c: 28, f: 0)],
      confidence: 0.8,
      source: 'grok',
    );
    expect(est.addedFatG, 0);
    expect(est.forLog().map((e) => e.name), ['Rice']);
    final withOil = est.copy(addedFatG: AddedFat.grams('Rice', FatAnswer.little, 1), fatAnswered: true);
    expect(withOil.forLog().last.name, 'Added oil');
  });
}
