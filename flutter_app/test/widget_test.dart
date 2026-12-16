import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:snapfast/app.dart';
import 'package:snapfast/data/db.dart';
import 'package:snapfast/data/settings.dart';
import 'package:snapfast/state/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Widget app(Settings settings) {
    return ProviderScope(
      overrides: [
        settingsSeedProvider.overrideWithValue(settings),
        settingsStoreProvider.overrideWithValue(MemorySettingsStore()),
        dbProvider.overrideWithValue(SnapFastDb.memory()),
      ],
      child: const SnapFastApp(),
    );
  }

  testWidgets('health acknowledgement cannot be skipped', (tester) async {
    await tester.pumpWidget(app(const Settings()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ob-just-start')));
    await tester.pumpAndSettle();
    expect(find.text('Health acknowledgement'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ob-next')));
    await tester.pump();
    expect(find.text('Health acknowledgement'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ob-ack')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ob-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fast-center')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('gentle mode hides the clock', (tester) async {
    await tester.pumpWidget(app(const Settings(onboarded: true, healthAck: true, gentle: true)));
    await tester.pumpAndSettle();
    final center = tester.widget<Text>(find.byKey(const Key('fast-center')));
    expect(center.data == 'Fasting' || center.data == 'Eating', isTrue);
    expect(center.data!.contains(':'), isFalse);
    expect(find.byKey(const Key('week-dots')), findsOneWidget);
    expect(find.byKey(const Key('streak-count')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('faith fasting hides the week and the streak', (tester) async {
    await tester.pumpWidget(app(const Settings(onboarded: true, healthAck: true, faith: true)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('week-dots')), findsNothing);
    expect(find.byKey(const Key('streak-count')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
