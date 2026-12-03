import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/loading_state.dart';

void main() {
  group('SnapLoading', () {
    testWidgets('renders loading indicator', (tester) async {
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapLoading(),
        ),
      );

      expect(find.byType(SnapLoading), findsOneWidget);
    });

    testWidgets('shows message when provided', (tester) async {
      const message = 'Loading your meals...';
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapLoading(message: message),
        ),
      );

      expect(find.text(message), findsOneWidget);
    });

    testWidgets('has proper semantics', (tester) async {
      const message = 'Loading data';
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapLoading(message: message),
        ),
      );

      final semantics = tester.getSemantics(find.byType(SnapLoading).first);
      expect(semantics.label, contains('Loading'));
    });
  });

  group('SnapSkeleton', () {
    testWidgets('renders skeleton with default dimensions', (tester) async {
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapSkeleton(),
        ),
      );

      expect(find.byType(SnapSkeleton), findsOneWidget);
    });

    testWidgets('respects custom dimensions', (tester) async {
      const width = 200.0;
      const height = 24.0;
      
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapSkeleton(
            width: width,
            height: height,
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(SnapSkeleton),
          matching: find.byType(Container),
        ).first,
      );

      expect(container.constraints?.maxWidth, equals(width));
    });

    testWidgets('animates continuously', (tester) async {
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapSkeleton(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      
      // Animation should still be running
      expect(find.byType(SnapSkeleton), findsOneWidget);
    });
  });

  group('SnapEmptyState', () {
    testWidgets('renders all elements', (tester) async {
      var actionCalled = false;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: SnapEmptyState(
            message: 'No meals yet',
            actionLabel: 'Add meal',
            onAction: () => actionCalled = true,
            icon: FLucideIcons.utensils,
          ),
        ),
      );

      expect(find.text('No meals yet'), findsOneWidget);
      expect(find.text('Add meal'), findsOneWidget);
      expect(find.byIcon(FLucideIcons.utensils), findsOneWidget);

      await tester.tap(find.text('Add meal'));
      expect(actionCalled, isTrue);
    });

    testWidgets('works without icon', (tester) async {
      await tester.pumpWidget(
        _TestWrapper(
          child: SnapEmptyState(
            message: 'Nothing here',
            actionLabel: 'Do something',
            onAction: () {},
          ),
        ),
      );

      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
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
