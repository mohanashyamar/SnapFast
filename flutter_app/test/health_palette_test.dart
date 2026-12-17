import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snapfast/features/health_chrome.dart';
import 'package:snapfast/platform/health_share.dart';
import 'package:snapfast/theme/palettes.dart';
import 'package:snapfast/theme/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sageLight = Color(0xFF3F6F5E);
  const sageDark = Color(0xFF9FD3BE);
  const tokenGreen = Color(0xFF1FBF86);
  const tokenGreenLight = Color(0xFF0E7A56);

  void rejectSage(Color color) {
    expect(color, isNot(sageLight));
    expect(color, isNot(sageDark));
    expect(color, isNot(tokenGreen));
    expect(color, isNot(tokenGreenLight));
    expect(color, isNot(SnapPalette.sage.fasting));
  }

  Widget host(SnapPalette palette, Widget child) {
    return SnapCanvas(
      dark: false,
      child: SnapPaletteScope(
        palette: palette,
        child: Directionality(textDirection: TextDirection.ltr, child: Material(child: child)),
      ),
    );
  }

  test('health screens do not hardcode a sage accent', () {
    for (final path in const [
      'lib/features/health_share_page.dart',
      'lib/features/health_devices_body.dart',
      'lib/features/health_chrome.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('SnapTokens.fasting')), reason: path);
      expect(source, isNot(contains('SnapPalette.sage')), reason: path);
      expect(source, isNot(contains('HairlineCard')), reason: path);
      expect(source, isNot(contains('RecessedBox')), reason: path);
      expect(source, isNot(contains('0xFF3F6F5E')), reason: path);
      expect(source, isNot(contains('0xFF1FBF86')), reason: path);
    }
  });

  testWidgets('health accents follow rose and sand', (tester) async {
    for (final id in const ['rose', 'sand']) {
      final palette = SnapPalettes.resolve(id, dark: false);
      rejectSage(palette.fasting);

      await tester.pumpWidget(host(palette, const HealthMark()));
      final painter = tester.widget<CustomPaint>(find.byType(CustomPaint)).painter! as HealthMarkPainter;
      expect(painter.accent, palette.fasting);
      expect(painter.ink, palette.ink);
      rejectSage(painter.accent);

      await tester.pumpWidget(host(palette, const HealthGlowCard(child: SizedBox(width: 120, height: 48))));
      final deco = tester.widget<DecoratedBox>(find.byType(DecoratedBox)).decoration as BoxDecoration;
      final shadow = deco.boxShadow!.single;
      expect(shadow.offset, Offset.zero);
      expect(shadow.color.withValues(alpha: 1), palette.fasting.withValues(alpha: 1));
      expect((deco.border! as Border).top.color.withValues(alpha: 1), palette.fasting.withValues(alpha: 1));

      await tester.pumpWidget(host(
        palette,
        HealthKindRow(icon: FLucideIcons.droplet, title: 'Water', body: HealthShareCopy.waterBody, value: true, onChanged: (_) {}),
      ));
      final sw = tester.widget<Switch>(find.byType(Switch));
      expect(sw.trackColor!.resolve({WidgetState.selected}), palette.fasting);
      expect(sw.thumbColor!.resolve({WidgetState.selected}), palette.ink);
      expect(tester.widget<Icon>(find.byIcon(FLucideIcons.droplet)).color, palette.fasting);

      await tester.pumpWidget(host(palette, const HealthFastNote()));
      expect(tester.widget<Icon>(find.byIcon(FLucideIcons.info)).color, palette.fasting);
      final title = tester.widget<Text>(find.text(HealthShareCopy.fastTitle));
      expect(title.style?.color, isNot(SnapTokens.pause));
      expect(title.style?.color, isNot(sageLight));
    }
  });
}
