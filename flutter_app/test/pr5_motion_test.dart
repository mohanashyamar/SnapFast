import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:snapfast/platform/haptics.dart';
import 'package:snapfast/theme/snap_motion.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/chrome.dart';

void main() {
  test('motion tokens stay short, calm, and settled', () {
    expect(SnapMotion.short, const Duration(milliseconds: 160));
    expect(SnapMotion.medium, const Duration(milliseconds: 300));
    expect(SnapMotion.long, const Duration(milliseconds: 720));
    expect(SnapMotion.short < SnapMotion.medium, isTrue);
    expect(SnapMotion.medium < SnapMotion.long, isTrue);
    expect(SnapMotion.standard, const Cubic(0.2, 0, 0, 1));
    expect(SnapMotion.enter, const Cubic(0.05, 0.7, 0.1, 1));
    expect(SnapMotion.settle.stiffness, 220);
    expect(SnapMotion.settle.damping, 22);
    expect(SnapMotion.slosh.stiffness, 140);
    expect(SnapMotion.slosh.damping, 12);
    expect(SnapMotion.reveal.stiffness, 90);
    expect(SnapMotion.reveal.damping, 16);
    expect(SnapMotion.quickSpring.stiffness, 800);
    expect(SnapMotion.effects.stiffness, 1600);
    expect(SnapMotion.effects.damping, 80);
    expect(SnapSprings.settle, SnapMotion.settle);
    expect(SnapSprings.slosh, SnapMotion.slosh);
    expect(SnapSprings.reveal, SnapMotion.reveal);
  });

  testWidgets('reduced motion honours both platform flags', (tester) async {
    final prior = SnapMotion.debugReduce;
    SnapMotion.debugReduce = null;
    addTearDown(() => SnapMotion.debugReduce = prior);

    Future<bool> read({bool disable = false, bool reduce = false}) async {
      late bool value;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: disable, reduceMotion: reduce),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(builder: (context) {
              value = SnapMotion.reduced(context);
              return const SizedBox();
            }),
          ),
        ),
      );
      return value;
    }

    expect(await read(), isFalse);
    expect(await read(disable: true), isTrue);
    expect(await read(reduce: true), isTrue);
    expect(await read(disable: true, reduce: true), isTrue);
    SnapMotion.debugReduce = true;
    expect(await read(), isTrue);
  });

  testWidgets('haptics follow the setting and ignore reduced motion', (tester) async {
    final played = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      played.add('${call.method}:${call.arguments}');
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    SnapHaptics.debugPlays = 0;
    await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: SizedBox()));
    final context = tester.element(find.byType(SizedBox));
    await SnapHaptics.light(context, enabled: false);
    await SnapHaptics.success(context, enabled: false);
    await SnapHaptics.selection(context, enabled: false);
    expect(SnapHaptics.debugPlays, 0);
    expect(played, isEmpty);
    expect(HapticsService.allowed(enabled: false, reduceMotion: true), isFalse);
    expect(HapticsService.allowed(enabled: true, reduceMotion: true), isTrue);

    await SnapHaptics.light(context, enabled: true);
    await SnapHaptics.selection(context, enabled: true);
    await SnapHaptics.success(context, enabled: true);
    await tester.pump(const Duration(milliseconds: 50));
    expect(SnapHaptics.debugPlays, 3);
    expect(played.where((call) => call.startsWith('HapticFeedback')), hasLength(4));

    final prior = SnapMotion.debugReduce;
    SnapMotion.debugReduce = true;
    addTearDown(() => SnapMotion.debugReduce = prior);
    await SnapHaptics.light(context, enabled: true);
    expect(SnapHaptics.debugPlays, 4);
  });

  testWidgets('a primary press scales unless motion is reduced', (tester) async {
    final prior = SnapMotion.debugReduce;
    addTearDown(() => SnapMotion.debugReduce = prior);

    Future<double> scale({required bool reduced, required bool down}) async {
      SnapMotion.debugReduce = reduced;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SnapCanvas(
            dark: true,
            child: FTheme(
              data: SnapThemes.dark,
              child: Center(child: SnapButton(label: 'Start fast', onPress: () {})),
            ),
          ),
        ),
      );
      if (down) {
        final gesture = await tester.startGesture(tester.getCenter(find.text('Start fast')));
        await tester.pump();
        final scale = tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 150));
        return scale;
      }
      return tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    }

    expect(await scale(reduced: true, down: true), 1);
    expect(await scale(reduced: false, down: false), 1);
    expect(await scale(reduced: false, down: true), lessThan(1));
  });
}
