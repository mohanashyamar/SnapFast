import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';
import 'package:snapfast/widgets/enhanced_feedback.dart';

void main() {
  group('SnapErrorCard', () {
    testWidgets('renders error message', (tester) async {
      const errorMessage = 'Something went wrong';
      
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapErrorCard(message: errorMessage),
        ),
      );

      expect(find.text(errorMessage), findsOneWidget);
      expect(find.byIcon(FLucideIcons.alertCircle), findsOneWidget);
    });

    testWidgets('shows action button when provided', (tester) async {
      var actionCalled = false;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: SnapErrorCard(
            message: 'Error occurred',
            actionLabel: 'Retry',
            onAction: () => actionCalled = true,
          ),
        ),
      );

      expect(find.text('Retry'), findsOneWidget);
      
      await tester.tap(find.text('Retry'));
      expect(actionCalled, isTrue);
    });

    testWidgets('can be dismissed', (tester) async {
      var dismissed = false;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: SnapErrorCard(
            message: 'Dismissible error',
            dismissible: true,
            onDismiss: () => dismissed = true,
          ),
        ),
      );

      await tester.tap(find.byIcon(FLucideIcons.x));
      expect(dismissed, isTrue);
    });
  });

  group('SnapSuccessCard', () {
    testWidgets('renders success message', (tester) async {
      const message = 'Operation successful!';
      
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapSuccessCard(message: message),
        ),
      );

      expect(find.text(message), findsOneWidget);
      expect(find.byIcon(FLucideIcons.checkCircle2), findsOneWidget);
    });

    testWidgets('can be dismissed', (tester) async {
      var dismissed = false;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: SnapSuccessCard(
            message: 'Success',
            onDismiss: () => dismissed = true,
          ),
        ),
      );

      expect(find.byIcon(FLucideIcons.x), findsOneWidget);
      await tester.tap(find.byIcon(FLucideIcons.x));
      expect(dismissed, isTrue);
    });
  });

  group('SnapInfoCard', () {
    testWidgets('renders info message', (tester) async {
      const message = 'Helpful tip';
      
      await tester.pumpWidget(
        const _TestWrapper(
          child: SnapInfoCard(message: message),
        ),
      );

      expect(find.text(message), findsOneWidget);
      expect(find.byIcon(FLucideIcons.info), findsOneWidget);
    });

    testWidgets('respects dismissible property', (tester) async {
      var dismissed = false;
      
      await tester.pumpWidget(
        _TestWrapper(
          child: SnapInfoCard(
            message: 'Info',
            onDismiss: () => dismissed = true,
          ),
        ),
      );

      await tester.tap(find.byIcon(FLucideIcons.x));
      expect(dismissed, isTrue);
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
