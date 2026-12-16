import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'package:snapfast/data/vision_client.dart';
import 'package:snapfast/domain/cuisine.dart';
import 'package:snapfast/domain/described_meal.dart';
import 'package:snapfast/domain/fast_glance.dart';
import 'package:snapfast/domain/fast_import.dart';
import 'package:snapfast/domain/fasting.dart';
import 'package:snapfast/domain/label_food.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/describe_meal_card.dart';
import 'package:snapfast/widgets/fast_import_sheet.dart';
import 'package:snapfast/widgets/label_food_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final dishes = CuisineDb([
    const Dish(cuisine: 'in', key: 'rice', english: 'Steamed rice', grams: 150, kcal: 190, p: 4, c: 40, f: 0.4),
  ]);

  test('a description becomes editable items, and stays on the phone when the proxy is quiet', () {
    final known = DescribedMeal.local('Steamed rice and a small soup', dishes);
    expect(known.items.single.name, 'Steamed rice');
    expect(known.items.single.macrosKnown, isTrue);
    expect(known.needsUserReview, isTrue);

    final unknown = DescribedMeal.local('leftover stew', dishes);
    expect(unknown.items.single.macrosKnown, isFalse);
    expect(unknown.canLog, isFalse);
    expect(unknown.name, 'leftover stew');

    final remote = DescribedMeal.choose(
      text: 'leftover stew',
      remote: DescribedMeal.local('leftover stew', dishes),
      dishes: dishes,
    );
    expect(remote.source, 'phone');
    expect(DescribedMeal.offlineNote, isNot(contains(RegExp(r'should|must|doctor|diagnos', caseSensitive: false))));
    expect(DescribedMeal.emptyNote.toLowerCase(), isNot(contains(RegExp(r'\d'))));
  });

  test('the proxy description is used when it returns items', () async {
    final client = VisionClient(
      httpClient: _Scripted({
        'kind': 'meal_text',
        'body': jsonEncode({
          'is_food': true,
          'confidence': 0.8,
          'items': [
            {'name': 'Oats', 'grams': 40, 'calories': 150, 'protein_g': 5, 'carbs_g': 27, 'fat_g': 3},
          ],
        }),
      }),
      url: 'https://snapfast-vision.snapfast-mohanashyam.workers.dev',
    );
    final estimate = await client.describe('oats');
    expect(estimate.items.single.name, 'Oats');
    expect(estimate.items.single.kcal, 150);
    expect(estimate.errorCode, isNull);

    final offline = VisionClient(online: false);
    final missed = await offline.describe('oats');
    expect(missed.errorCode, 'offline');
    final chosen = DescribedMeal.choose(text: 'oats', remote: missed, dishes: dishes);
    expect(chosen.source, 'phone');
    expect(chosen.items, isNotEmpty);
  });

  test('a label fills a custom food and a miss stays blank', () async {
    final parsed = LabelFood.parse('{"name":"Yogurt","grams":150,"calories":120,"protein_g":10,"carbs_g":8,"fat_g":4}');
    expect(parsed!.name, 'Yogurt');
    expect(parsed.kcal, 120);
    expect(LabelFood.parse('{"name":"Yogurt"}'), isNull);
    expect(LabelFood.offlineNote.toLowerCase(), isNot(contains(RegExp(r'should|must|doctor|diagnos'))));

    final client = VisionClient(
      httpClient: _Scripted({'kind': 'nutrition_label', 'body': '{"name":"Yogurt","serving_g":150,"calories":120,"protein_g":10,"carbs_g":8,"fat_g":4}'}),
      url: 'https://snapfast-vision.snapfast-mohanashyam.workers.dev',
    );
    final food = await client.readLabel(Uint8List.fromList([1, 2, 3]));
    expect(food!.grams, 150);
    expect(await VisionClient(online: false).readLabel(Uint8List(1)), isNull);
  });

  test('glance copy and stage notes respect Gentle and Faith', () {
    final gentle = FastGlance.text(
      gentle: true,
      faith: false,
      cap: true,
      eating: false,
      fastingOff: false,
      stage: Stage.ketosis,
      elapsedHours: 20,
      targetHours: 16,
    );
    expect(gentle.title, 'Fasting');
    expect(gentle.body, isNot(contains(RegExp(r'\d|Ketosis|Autophagy|Fat burn'))));
    expect(gentle.progress, 0);

    final faith = FastGlance.text(
      gentle: false,
      faith: true,
      cap: false,
      eating: false,
      fastingOff: false,
      stage: Stage.autophagy,
      elapsedHours: 26,
      targetHours: 16,
    );
    expect(faith.title, 'Fasting');
    expect(faith.body, isNot(contains(RegExp(r'Ketosis|Autophagy|Fat burn|\d'))));

    final eating = FastGlance.text(
      gentle: false,
      faith: true,
      cap: false,
      eating: true,
      fastingOff: false,
      stage: Stage.fed,
      elapsedHours: 0,
      targetHours: 16,
    );
    expect(eating.title, 'Eating window');

    final start = DateTime(2026, 1, 2, 8);
    final now = start.add(const Duration(minutes: 1));
    expect(StageAlerts.plan(enabled: false, gentle: false, faith: false, cap: false, activeFastStartMs: start.millisecondsSinceEpoch, now: now), isEmpty);
    final faithNotes = StageAlerts.plan(enabled: true, gentle: false, faith: true, cap: false, activeFastStartMs: start.millisecondsSinceEpoch, now: now);
    expect(faithNotes, isEmpty);
    final capped = StageAlerts.plan(enabled: true, gentle: true, faith: false, cap: true, activeFastStartMs: start.millisecondsSinceEpoch, now: now);
    expect(capped.map((note) => note.body).join(' '), isNot(contains(RegExp(r'Ketosis|Autophagy'))));
    expect(capped.map((note) => note.body).join(' '), contains('Settling in'));
    expect(capped.every((note) => note.body.contains('not advice')), isTrue);
    final open = StageAlerts.plan(enabled: true, gentle: false, faith: false, cap: false, activeFastStartMs: start.millisecondsSinceEpoch, now: now);
    expect(open.map((note) => note.body).join(' '), contains('Deep in your fast'));
  });

  test('Zero and Fasty exports preview and skip fasts already here', () {
    final zero = FastImport.parse('Start,End,Hours\n2026-01-02 08:00:00,2026-01-02 20:00:00,12\n');
    expect(zero.single.kind, 'zero');
    expect(zero.single.hours, 12);

    final fasty = FastImport.parse('Date,Start,End,Duration\n1/2/2026,20:00,08:00,12:00\n');
    expect(fasty.single.kind, 'fasty');
    expect(fasty.single.end.day, 3);
    expect(fasty.single.hours, 12);

    final existing = zero.single.start.millisecondsSinceEpoch + 20000;
    final fresh = FastImport.fresh([...zero, ...fasty], [existing]);
    expect(fresh, hasLength(1));
    expect(fresh.single.kind, 'fasty');

    final calm = FastImport.preview(added: fresh.length, skipped: 1, gentle: true);
    expect(calm, FastImport.gentleAdded);
    expect(calm, isNot(contains(RegExp(r'\d'))));
    expect(FastImport.preview(added: 2, skipped: 1, gentle: false), '2 fasts can be added. 1 already here stay as they are.');
    expect(FastImport.preview(added: 0, skipped: 1, gentle: false), FastImport.alreadyHere);
    expect(FastImport.parse('hello'), isEmpty);
    expect(FastImport.preview(added: 0, skipped: 0, gentle: false), FastImport.noneFound);
  });

  testWidgets('describe, label, and import stay inside 320 and 360 at 1x and 2x', (tester) async {
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final field = TextEditingController();
    addTearDown(field.dispose);

    Widget host(Widget child) {
      return SnapCanvas(
        dark: true,
        child: FTheme(
          data: SnapThemes.dark,
          child: Directionality(textDirection: TextDirection.ltr, child: child),
        ),
      );
    }

    Widget page(Widget child) {
      return MaterialApp(theme: ThemeData.dark(), home: host(child));
    }

    for (final size in const [Size(320, 568), Size(360, 640)]) {
      await tester.binding.setSurfaceSize(size);
      for (final scale in const [1.0, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final label = '${size.width.toInt()}x${size.height.toInt()} at ${scale}x';
        await tester.pumpWidget(page(ListView(children: [
          DescribeMealCard(controller: field, onEstimate: () {}, onSpeak: () {}),
        ])));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Describe $label');
        expect(find.byKey(const Key('describe-estimate')), findsOneWidget);
        expect(find.byKey(const Key('describe-speak')), findsOneWidget);

        await tester.pumpWidget(page(FastImportSheet(existingStartMs: const [], gentle: true, onAdd: (_) {})));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Import $label');
        expect(find.text('Preview'), findsOneWidget);

        await tester.pumpWidget(page(LabelFoodSheet(food: null, note: LabelFood.offlineNote, onSave: (_) {})));
        await tester.pump();
        expect(tester.takeException(), isNull, reason: 'Label $label');
        expect(find.text(LabelFood.offlineNote), findsOneWidget);
      }
    }
  });
}

class _Scripted extends http.BaseClient {
  _Scripted(this.script);
  final Map<String, String> script;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final raw = request is http.Request ? request.body : '';
    expect(raw, contains('"kind":"${script['kind']}"'));
    final bytes = utf8.encode(script['body']!);
    return http.StreamedResponse(Stream.value(bytes), 200);
  }
}
