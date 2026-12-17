import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:image/image.dart' as img;

import 'package:snapfast/domain/cuisine.dart';
import 'package:snapfast/domain/diet.dart';
import 'package:snapfast/domain/food_match.dart';
import 'package:snapfast/domain/food_recall.dart';
import 'package:snapfast/domain/vision.dart';
import 'package:snapfast/features/capture_guide.dart';
import 'package:snapfast/features/food_select.dart';
import 'package:snapfast/theme/diet_palette.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/meal_editor.dart';
import 'package:snapfast/widgets/snap_scene.dart';

import 'visual_audit_test.dart';

/// Capture, result, and food selection in Light and Dark, for veg and non-veg.
/// Set SNAPFAST_SHOTS to a directory to write PNGs. The test still renders without it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuditFonts);

  test('an unset diet leaves Sage, Rose, and Sand in place', () {
    for (final id in ['sage', 'rose', 'sand']) {
      for (final dark in [false, true]) {
        final palette = SnapPalettes.resolve(id, dark: dark);
        final scoped = DietPalette.scope(
          DietKind.unset,
          dark: dark,
          fallback: palette,
        );
        expect(identical(scoped, palette), isTrue);
        expect(palette.id, id);
      }
    }
    expect(
      SnapPalettes.resolve('sage', dark: false).fasting,
      const Color(0xFF3F6F5E),
    );
    expect(
      SnapPalettes.resolve('sage', dark: true).fasting,
      const Color(0xFF9FD3BE),
    );
    expect(
      SnapPalettes.resolve('rose', dark: false).fasting,
      const Color(0xFF8E4A5C),
    );
    expect(
      SnapPalettes.resolve('rose', dark: true).fasting,
      const Color(0xFFF0C2CC),
    );
    expect(
      SnapPalettes.resolve('sand', dark: false).fasting,
      const Color(0xFF7A4E2D),
    );
    expect(
      SnapPalettes.resolve('sand', dark: true).fasting,
      const Color(0xFFE6C7A2),
    );
    expect(
      DietPalette.scope(
        DietKind.vegetarian,
        dark: false,
        fallback: SnapPalette.sage,
      ).id,
      'diet-veg',
    );
    expect(
      DietPalette.scope(
        DietKind.nonVegetarian,
        dark: true,
        fallback: SnapPalette.sage,
      ).id,
      'diet-warm',
    );
  });

  testWidgets('capture, result, and selection render for veg and non-veg', (
    tester,
  ) async {
    final dir = Platform.environment['SNAPFAST_SHOTS'];
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final book = CuisineDb.merge(
      CuisineDb.parse(
        File('assets/dishes.json').readAsStringSync(),
        File('assets/regional_dishes.json').readAsStringSync(),
      ),
      File('assets/household_dishes.json').readAsStringSync(),
    );
    final suggestions = FoodMatch.rank(book, 'roti', limit: 3);
    final dishes = FoodMatch.rank(
      book,
      'dal',
      diet: DietKind.vegetarian,
      limit: 6,
    ).map((hit) => hit.dish).toList();
    final recent = [
      const RecalledFood(
        name: 'Roti / chapati',
        grams: 36,
        kcal: 73,
        p: 2.1,
        c: 12.8,
        f: 1.3,
        lastMs: 1,
        count: 4,
        pinned: true,
      ),
    ];
    final query = TextEditingController(text: 'dal');
    addTearDown(query.dispose);

    const estimate = MealEstimate(
      items: [
        MealItem(
          name: 'Roti / chapati',
          grams: 36,
          kcal: 73,
          p: 2.1,
          c: 12.8,
          f: 1.3,
        ),
      ],
      confidence: 0.72,
      source: 'grok',
    );

    for (final dark in [false, true]) {
      for (final kind in [DietKind.vegetarian, DietKind.nonVegetarian]) {
        final tone = dark ? 'dark' : 'light';
        final diet = kind == DietKind.vegetarian ? 'veg' : 'nonveg';
        final accent = DietPalette.of(kind, dark: dark).accent;
        await _frame(
          tester,
          dark: dark,
          kind: kind,
          child: ColoredBox(
            color: const Color(0xFF1A1F24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CaptureCorners(color: accent),
                  const SizedBox(height: 16),
                  CaptureGuide(accent: accent),
                ],
              ),
            ),
          ),
        );
        expect(find.byKey(const Key('capture-guide')), findsOneWidget);
        await _shoot(tester, dir, 'capture-$tone-$diet');

        await _frame(
          tester,
          dark: dark,
          kind: kind,
          child: MealEditor(
            draft: MealDraft(estimate: estimate),
            gentle: false,
            diet: kind,
            suggestions: suggestions,
            onSave: (_) {},
          ),
        );
        expect(find.text('Estimated'), findsOneWidget);
        expect(find.text('72% from the photo'), findsOneWidget);
        await _shoot(tester, dir, 'result-$tone-$diet');

        await _frame(
          tester,
          dark: dark,
          kind: kind,
          child: FoodSelectPane(
            query: query,
            diet: kind,
            gentle: false,
            category: null,
            onCategory: (_) {},
            recent: recent,
            favourites: const [],
            frequent: const [],
            dishes: dishes,
            packaged: const [],
            onDish: (_) {},
            onPortion: (_, _) {},
            onRecalled: (_) {},
            onPackaged: (_) {},
            onThali: () {},
            onPackagedSearch: () {},
            busy: false,
          ),
        );
        expect(find.byKey(const Key('food-select')), findsOneWidget);
        await _shoot(tester, dir, 'selection-$tone-$diet');
      }
    }
    if (dir != null && dir.isNotEmpty) _grid(dir);
  });

  testWidgets('dark mode food text is light on dark surfaces', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final book = CuisineDb.merge(
      CuisineDb.parse(
        File('assets/dishes.json').readAsStringSync(),
        File('assets/regional_dishes.json').readAsStringSync(),
      ),
      File('assets/household_dishes.json').readAsStringSync(),
    );
    final dishes = FoodMatch.rank(
      book,
      'dal',
      diet: DietKind.nonVegetarian,
      limit: 6,
    ).map((hit) => hit.dish).toList();
    final query = TextEditingController(text: 'dal');
    addTearDown(query.dispose);
    const estimate = MealEstimate(
      items: [
        MealItem(
          name: 'Roti / chapati',
          grams: 36,
          kcal: 73,
          p: 2.1,
          c: 12.8,
          f: 1.3,
        ),
      ],
      confidence: 0.72,
      source: 'grok',
    );

    await _frame(
      tester,
      dark: true,
      kind: DietKind.nonVegetarian,
      child: MealEditor(
        draft: MealDraft(estimate: estimate),
        gentle: false,
        diet: DietKind.nonVegetarian,
        suggestions: FoodMatch.rank(book, 'roti', limit: 3),
        onSave: (_) {},
      ),
    );
    for (final label in ['Roti / chapati', '36 g', '73 kcal']) {
      _expectLightOnDark(tester, label);
    }
    expect(find.byType(SnapMark), findsNothing);
    expect(
      _fill(tester, find.byKey(const Key('meal-add'))),
      DietPalette.warmDark.accent,
    );
    _expectDarkSurfaces(tester);
    _expectSoftCards(tester);

    await _frame(
      tester,
      dark: true,
      kind: DietKind.nonVegetarian,
      child: FoodSelectPane(
        query: query,
        diet: DietKind.nonVegetarian,
        gentle: false,
        category: null,
        onCategory: (_) {},
        recent: const [],
        favourites: const [],
        frequent: const [],
        dishes: dishes,
        packaged: const [],
        onDish: (_) {},
        onPortion: (_, _) {},
        onRecalled: (_) {},
        onPackaged: (_) {},
        onThali: () {},
        onPackagedSearch: () {},
        busy: false,
      ),
    );
    for (final label in ['Non-vegetarian', 'Matches', 'Dal']) {
      _expectLightOnDark(tester, label);
    }
    expect(
      _fill(tester, find.byKey(const Key('food-thali'))),
      DietPalette.warmDark.accent,
    );
    _expectDarkSurfaces(tester);
    _expectSoftCards(tester);
  });
}

void _expectLightOnDark(WidgetTester tester, String label) {
  final finder = find.text(label);
  expect(finder, findsWidgets, reason: label);
  final element = tester.element(finder.first);
  final widget = tester.widget<Text>(finder.first);
  final color = DefaultTextStyle.of(element).style.merge(widget.style).color;
  expect(color, isNotNull, reason: label);
  final ink = color!;
  expect(
    ink.computeLuminance(),
    greaterThan(SnapColors.darkColors.canvas.computeLuminance()),
    reason: label,
  );
  expect(
    DietPalette.contrast(ink, SnapColors.darkColors.canvas),
    greaterThanOrEqualTo(4.5),
    reason: '$label on canvas',
  );
  expect(
    DietPalette.contrast(ink, SnapColors.darkColors.card),
    greaterThanOrEqualTo(4.5),
    reason: '$label on card',
  );
}

Color? _fill(WidgetTester tester, Finder root) {
  final boxes = tester.widgetList<DecoratedBox>(
    find.descendant(of: root, matching: find.byType(DecoratedBox)),
  );
  for (final box in boxes) {
    final decoration = box.decoration;
    if (decoration is ShapeDecoration && decoration.color != null) {
      return decoration.color;
    }
    if (decoration is BoxDecoration && decoration.color != null) {
      return decoration.color;
    }
  }
  return null;
}

void _expectDarkSurfaces(WidgetTester tester) {
  for (final box in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final color = switch (box.decoration) {
      ShapeDecoration(color: final paint?) => paint,
      BoxDecoration(color: final paint?) => paint,
      _ => null,
    };
    if (color == null || color.a == 0) continue;
    expect(
      color.computeLuminance(),
      lessThan(0.85),
      reason: 'dark food chrome should not use a solid white fill',
    );
  }
}

void _expectSoftCards(WidgetTester tester) {
  var cards = 0;
  for (final box in tester.widgetList<DecoratedBox>(
    find.byType(DecoratedBox),
  )) {
    final decoration = box.decoration;
    if (decoration is! BoxDecoration ||
        decoration.boxShadow == null ||
        decoration.boxShadow!.isEmpty) {
      continue;
    }
    if (decoration.color != SnapColors.darkColors.card) continue;
    cards += 1;
    expect(decoration.boxShadow!.single.offset, Offset.zero);
    expect(decoration.boxShadow!.single.color, SnapColors.darkColors.lift);
  }
  expect(cards, greaterThan(0));
}

/// Capture, result, and selection. Rows are light veg, light non-veg, dark veg, dark non-veg.
void _grid(String dir) {
  const rows = [
    ['capture-light-veg', 'result-light-veg', 'selection-light-veg'],
    ['capture-light-nonveg', 'result-light-nonveg', 'selection-light-nonveg'],
    ['capture-dark-veg', 'result-dark-veg', 'selection-dark-veg'],
    ['capture-dark-nonveg', 'result-dark-nonveg', 'selection-dark-nonveg'],
  ];
  const tileW = 390;
  const tileH = 844;
  const gap = 16;
  final grid = img.Image(
    width: tileW * 3 + gap * 4,
    height: tileH * 4 + gap * 5,
  );
  img.fill(grid, color: img.ColorRgb8(18, 22, 28));
  for (var r = 0; r < rows.length; r++) {
    for (var c = 0; c < 3; c++) {
      final tile = img.decodePng(
        File('$dir/${rows[r][c]}.png').readAsBytesSync(),
      );
      if (tile == null) continue;
      img.compositeImage(
        grid,
        img.copyResize(tile, width: tileW, height: tileH),
        dstX: gap + c * (tileW + gap),
        dstY: gap + r * (tileH + gap),
      );
    }
  }
  File('$dir/grid.png').writeAsBytesSync(img.encodePng(grid));
}

Future<void> _frame(
  WidgetTester tester, {
  required Widget child,
  required bool dark,
  required DietKind kind,
}) async {
  final sage = SnapPalettes.resolve('sage', dark: dark);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: const Key('food-shot'),
        child: SnapPaletteScope(
          palette: DietPalette.scope(kind, dark: dark, fallback: sage),
          child: SnapCanvas(
            dark: dark,
            child: FBasicTheme(
              data: dark ? SnapThemes.dark : SnapThemes.light,
              child: ColoredBox(
                color: dark ? SnapTokens.canvas : SnapTokens.canvasLight,
                child: SizedBox(width: 390, height: 844, child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _shoot(WidgetTester tester, String? dir, String name) async {
  final error = tester.takeException();
  if (error != null) fail('$name: $error');
  if (dir == null || dir.isEmpty) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('food-shot')),
  );
  final image = await tester.runAsync(() => boundary.toImage(pixelRatio: 2));
  if (image == null) return;
  final bytes = await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.png),
  );
  if (bytes == null) return;
  final file = File('$dir/$name.png');
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes.buffer.asUint8List());
}
