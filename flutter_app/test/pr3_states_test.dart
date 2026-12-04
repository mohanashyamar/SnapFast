import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:snapfast/app.dart';
import 'package:snapfast/data/account.dart';
import 'package:snapfast/features/me_pages.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/domain/circles.dart';
import 'package:snapfast/domain/surface_copy.dart';
import 'package:snapfast/platform/billing.dart';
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
    expect(SurfaceCopy.proPricesPending, 'Prices will show here once the store lists SnapFast Pro.');
    expect(SurfaceCopy.proPricesPending.contains(RegExp(r'[$€£]|[0-9]')), isFalse);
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

  testWidgets('photo consent and Google sign-in stay above backup, and delete stays disabled offline', (tester) async {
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
    expect(find.text('Allow meal photo analysis'), findsOneWidget);
    expect(find.byKey(const Key('google-sign-in')), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Allow meal photo analysis')).dy, lessThan(tester.getTopLeft(find.text('BACKUP')).dy));
    expect(find.text(SurfaceCopy.backupOffline), findsOneWidget);
    await _showAccountEnd(tester);
    expect(find.text(SurfaceCopy.accountOffline), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(const Key('delete-account'))).dy, greaterThan(tester.getTopLeft(find.byKey(const Key('import-fasts'))).dy));
    final button = tester.widget<FButton>(find.byKey(const Key('delete-account')));
    expect(button.onPress, isNull);
    expect(button.variant, FButtonVariant.outline);
    expect(find.text('Type DELETE'), findsNothing);
    expect(await db.allMeals(), hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('a signed-in account deletes only after DELETE is typed', (tester) async {
    tester.view.physicalSize = const Size(520, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 1, name: 'Oats', calories: 100, proteinG: 4, carbsG: 12, fatG: 2));
    final account = _ReadyAccount();
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true), db, account));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account & Backup'));
    await tester.pumpAndSettle();
    await _showAccountEnd(tester);
    expect(find.text(SurfaceCopy.accountOffline), findsNothing);
    final button = tester.widget<FButton>(find.byKey(const Key('delete-account')));
    expect(button.variant, FButtonVariant.destructive);
    expect(button.onPress, isNotNull);
    await tester.tap(find.byKey(const Key('delete-account')));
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
    expect(account.deleted, isTrue);
    expect(await db.allMeals(), isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('a failed delete leaves the log on this phone', (tester) async {
    tester.view.physicalSize = const Size(520, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = SnapFastDb.memory();
    addTearDown(db.close);
    await db.insertMeal(MealRowsCompanion.insert(timestamp: 1, name: 'Oats', calories: 100, proteinG: 4, carbsG: 12, fatG: 2));
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true), db, _ReadyAccount(fail: true)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account & Backup'));
    await tester.pumpAndSettle();
    await _showAccountEnd(tester);
    await tester.tap(find.byKey(const Key('delete-account')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    tester.widget<EditableText>(find.descendant(of: find.byKey(const Key('delete-account-word')), matching: find.byType(EditableText))).controller.text = 'DELETE';
    await tester.pump();
    final press = tester.widget<SnapButton>(find.byKey(const Key('delete-account-confirm'))).onPress;
    unawaited(Future<void>.sync(press!));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(await db.allMeals(), hasLength(1));
    await _showAccountTop(tester);
    expect(find.text(SurfaceCopy.accountFailed), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('Continue keeps plan descriptors and one store note when no price is loaded', (tester) async {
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
    expect(find.text(SurfaceCopy.proYearlyDetail), findsOneWidget);
    expect(find.text(SurfaceCopy.proMonthlyDetail), findsOneWidget);
    expect(find.text(SurfaceCopy.proLifetimeDetail), findsOneWidget);
    expect(find.text(SurfaceCopy.proPricesPending), findsOneWidget);
    expect(find.text(SurfaceCopy.proNoPlan), findsNothing);
    expect(find.text('Best value'), findsNothing);
    expect(find.textContaining(RegExp(r'[$€£]')), findsNothing);
    expect(tester.widget<SnapButton>(find.byKey(const Key('pro-yearly'))).onPress, isNull);
  });

  testWidgets('a listed yearly price keeps Best value and enables Continue', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 400));
    });
    final billing = MemoryBillingGateway()
      ..offers = const [
        StoreOffer(basePlanId: 'yearly', price: 'US\$29.99', offerToken: 'y'),
        StoreOffer(basePlanId: 'monthly', price: 'US\$4.99', offerToken: 'm'),
        StoreOffer(basePlanId: 'lifetime', price: 'US\$79.99', offerToken: 'l'),
      ];
    await tester.pumpWidget(_app(const Settings(onboarded: true, healthAck: true), null, null, billing));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SnapFast Pro'));
    await tester.pumpAndSettle();
    expect(find.text('Best value'), findsOneWidget);
    expect(find.text('US\$29.99'), findsOneWidget);
    expect(find.text('US\$4.99'), findsOneWidget);
    expect(find.text('US\$79.99'), findsOneWidget);
    expect(find.text(SurfaceCopy.proPricesPending), findsNothing);
    expect(find.text(SurfaceCopy.proYearlyDetail), findsNothing);
    expect(tester.widget<SnapButton>(find.byKey(const Key('pro-yearly'))).onPress, isNotNull);
  });
}

Future<void> _showAccountTop(WidgetTester tester) async {
  final lists = find.descendant(
    of: find.byType(AccountPage),
    matching: find.byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down),
  );
  final states = tester.stateList<ScrollableState>(lists).toList();
  states.sort((a, b) => b.position.maxScrollExtent.compareTo(a.position.maxScrollExtent));
  states.first.position.jumpTo(0);
  await tester.pump();
}

Future<void> _showAccountEnd(WidgetTester tester) async {
  final target = find.byKey(const Key('delete-account'));
  final lists = find.descendant(
    of: find.byType(AccountPage),
    matching: find.byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down),
  );
  for (var i = 0; i < 6 && target.hitTestable().evaluate().isEmpty; i++) {
    final states = tester.stateList<ScrollableState>(lists).toList();
    if (states.isEmpty) break;
    states.sort((a, b) => b.position.maxScrollExtent.compareTo(a.position.maxScrollExtent));
    final position = states.first.position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();
  }
  expect(target, findsOneWidget);
}

Widget _app(Settings settings, [SnapFastDb? db, AccountService? account, BillingGateway? billing]) {
  return ProviderScope(
    overrides: [
      settingsSeedProvider.overrideWithValue(settings),
      settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
      dbProvider.overrideWithValue(db ?? SnapFastDb.memory()),
      if (account != null) accountProvider.overrideWithValue(account),
      if (billing != null) billingGatewayProvider.overrideWithValue(billing),
    ],
    child: const SnapFastApp(),
  );
}

class _ReadyAccount extends AccountService {
  _ReadyAccount({this.fail = false});

  final bool fail;
  var deleted = false;

  @override
  bool get configured => true;

  @override
  bool get canBackup => true;

  @override
  Future<void> deleteAccount() async {
    if (fail) throw Exception('network');
    deleted = true;
  }
}
