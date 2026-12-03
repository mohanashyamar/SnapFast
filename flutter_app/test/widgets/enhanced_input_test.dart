import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/enhanced_input.dart';

void main() {
  group('EnhancedTextField', () {
    testWidgets('renders with label and hint', (tester) async {
      final controller = TextEditingController();
      
      await tester.pumpWidget(
        _TestWrapper(
          child: EnhancedTextField(
            controller: controller,
            label: 'Name',
            hint: 'Enter your name',
          ),
        ),
      );

      expect(find.text('Enter your name'), findsOneWidget);
    });

    testWidgets('shows validation error', (tester) async {
      final controller = TextEditingController(text: 'ab');
      
      await tester.pumpWidget(
        _TestWrapper(
          child: EnhancedTextField(
            controller: controller,
            label: 'Name',
            validator: (value) {
              if (value == null || value.length < 3) {
                return 'Must be at least 3 characters';
              }
              return null;
            },
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Must be at least 3 characters'), findsOneWidget);
      expect(find.byIcon(FLucideIcons.alertCircle), findsOneWidget);
    });

    testWidgets('clears error when fixed', (tester) async {
      final controller = TextEditingController(text: 'ab');
      
      await tester.pumpWidget(
        _TestWrapper(
          child: EnhancedTextField(
            controller: controller,
            label: 'Name',
            validator: (value) {
              if (value == null || value.length < 3) {
                return 'Too short';
              }
              return null;
            },
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Too short'), findsOneWidget);

      controller.text = 'abc';
      await tester.pump();
      expect(find.text('Too short'), findsNothing);
    });
  });

  group('NumberInput', () {
    testWidgets('displays value and label', (tester) async {
      await tester.pumpWidget(
        _TestWrapper(
          child: NumberInput(
            value: 5,
            onChanged: (_) {},
            label: 'Count',
            unit: 'items',
          ),
        ),
      );

      expect(find.text('Count'), findsOneWidget);
      expect(find.text('5items'), findsOneWidget);
    });

    testWidgets('increments value', (tester) async {
      var value = 5;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: StatefulBuilder(
            builder: (context, setState) {
              return NumberInput(
                value: value,
                onChanged: (newValue) {
                  setState(() => value = newValue);
                },
                label: 'Count',
              );
            },
          ),
        ),
      );

      await tester.tap(find.byIcon(FLucideIcons.plus));
      await tester.pump();
      
      expect(value, equals(6));
    });

    testWidgets('decrements value', (tester) async {
      var value = 5;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: StatefulBuilder(
            builder: (context, setState) {
              return NumberInput(
                value: value,
                onChanged: (newValue) {
                  setState(() => value = newValue);
                },
                label: 'Count',
              );
            },
          ),
        ),
      );

      await tester.tap(find.byIcon(FLucideIcons.minus));
      await tester.pump();
      
      expect(value, equals(4));
    });

    testWidgets('respects min and max bounds', (tester) async {
      var value = 0;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: StatefulBuilder(
            builder: (context, setState) {
              return NumberInput(
                value: value,
                onChanged: (newValue) {
                  setState(() => value = newValue);
                },
                label: 'Count',
                min: 0,
                max: 10,
              );
            },
          ),
        ),
      );

      // Try to go below min
      await tester.tap(find.byIcon(FLucideIcons.minus));
      await tester.pump();
      expect(value, equals(0));

      // Set to max
      value = 10;
      await tester.pumpWidget(
        _TestWrapper(
          child: StatefulBuilder(
            builder: (context, setState) {
              return NumberInput(
                value: value,
                onChanged: (newValue) {
                  setState(() => value = newValue);
                },
                label: 'Count',
                min: 0,
                max: 10,
              );
            },
          ),
        ),
      );

      // Try to go above max
      await tester.tap(find.byIcon(FLucideIcons.plus));
      await tester.pump();
      expect(value, equals(10));
    });
  });

  group('EnhancedSlider', () {
    testWidgets('displays value and label', (tester) async {
      await tester.pumpWidget(
        _TestWrapper(
          child: EnhancedSlider(
            value: 0.5,
            onChanged: (_) {},
            label: 'Portion',
            formatValue: (v) => '${(v * 100).toInt()}%',
          ),
        ),
      );

      expect(find.text('Portion'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
    });

    testWidgets('updates value on drag', (tester) async {
      var value = 0.5;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: StatefulBuilder(
            builder: (context, setState) {
              return EnhancedSlider(
                value: value,
                onChanged: (newValue) {
                  setState(() => value = newValue);
                },
                label: 'Amount',
                min: 0,
                max: 1,
              );
            },
          ),
        ),
      );

      final sliderFinder = find.byType(GestureDetector).first;
      await tester.drag(sliderFinder, const Offset(100, 0));
      await tester.pump();

      // Value should have changed from drag
      expect(value, isNot(equals(0.5)));
    });
  });
}

class _TestWrapper extends StatelessWidget {
  const _TestWrapper({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FTheme(
      data: FThemeData(
        touch: true,
        colorScheme: FColorScheme.light,
      ),
      child: SnapCanvas(
        dark: false,
        child: SnapPaletteScope(
          palette: SnapPalettes.garden(dark: false),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
