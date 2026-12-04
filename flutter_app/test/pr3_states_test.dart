import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:snapfast/app.dart';
import 'package:snapfast/features/me_pages.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/circles.dart';
import 'package:snapfast/domain/surface_copy.dart';
import 'package:snapfast/state/providers.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';
import 'package:snapfast/widgets/loading_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('clearing the local log removes meals and leaves a later insert alone', () async {
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 1, name: 'Oats', calories: 100, proteinG: 4, carbsG: 12, fatG: 2));
    expect(await db.allMeals(), hasLength(1));
    await db.clearLocal();
    expect(await db.allMeals(), isEmpty);
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 2, name: 'Rice', calories: 180, proteinG: 4, carbsG: 40, fatG: 1));
    expect(await db.allMeals(), hasLength(1));
  });

  test('circles and backup say they are offline when no account is set up', () {
    expect(CircleCopy.offline, 'Circles are offline. This build has no account set up.');
    expect(SurfaceCopy.backupOffline, 'Backup is offline. This build has no account set up.');
    expect(SurfaceCopy.proNoPlan, 'The store has no plan yet.');
    expect(SurfaceCopy.proNoPlan.contains(RegExp(r'[$€£]|[0-9]')), isFalse);
  });

  testWidgets('loading bones come from skeletonizer and do not animate', (tester) async {
    await tester.pumpWidget(const MediaQuery(
      data: MediaQueryData(),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SnapCanvas(dark: false, child: SnapSkeleton(lines: 2)),
      ),
    ));
    expect(tester.widget(find.byKey(const Key('snap-skeleton'))), isA<Skeletonizer>());
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('delete account asks for DELETE and does not clear the log while offline', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 1, name: 'Oats', calories: 100, proteinG: 4, carbsG: 12, fatG: 2));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true), db));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account & Backup'));
    await tester.pumpAndSettle();
    expect(find.text(SurfaceCopy.backupOffline), findsOneWidget);
    final list = find.descendant(of: find.byType(AccountPage), matching: find.byType(Scrollable));
    tester.state<ScrollableState>(list).position.jumpTo(tester.state<ScrollableState>(list).position.maxScrollExtent);
    await tester.pump();
    expect(find.text(SurfaceCopy.accountOffline), findsOneWidget);
    final button = find.byKey(const Key('delete-account'));
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tapAt(tester.getRect(button).center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Type DELETE'), findsOneWidget);
    final confirm = find.byKey(const Key('delete-account-confirm'));
    expect(tester.widget<SnapButton>(confirm).onPress, isNull);
    expect(await db.allMeals(), hasLength(1));
    tester.widget<EditableText>(find.descendant(of: find.byKey(const Key('delete-account-word')), matching: find.byType(EditableText))).controller.text = 'DELETE';
    await tester.pump();
    final press = tester.widget<SnapButton>(confirm).onPress;
    expect(press, isNotNull);
    unawaited(Future<void>.sync(press!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(SurfaceCopy.accountOffline), findsWidgets);
    expect(await db.allMeals(), hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Continue says the store has no plan and does not invent a price', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
    });
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SnapFast Pro'));
    await tester.pumpAndSettle();
    expect(find.text(SurfaceCopy.proNoPlan), findsWidgets);
    expect(find.text('One payment a year'), findsNothing);
    expect(find.text('Billed each month'), findsNothing);
    expect(find.textContaining(RegExp(r'[$€£]')), findsNothing);
    expect(find.byKey(const Key('pro-yearly')), findsOneWidget);
  });
}

Widget _app(Settings settings, [SnapFastDb? db]) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
    ],
    child: const SnapFastApp(),
  );
}
