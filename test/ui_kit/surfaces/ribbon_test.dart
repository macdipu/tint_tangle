import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/surfaces/ribbon.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';

import 'surfaces_harness.dart';

void main() {
  final h = SurfacesHarness();

  testWidgets('shows the title at the fixed ribbon height', (tester) async {
    await tester.pumpWidget(h.app(const Center(child: Ribbon('Level 12'))));
    expect(find.text('Level 12'), findsOneWidget);
    final size = tester.getSize(find.byType(Ribbon));
    expect(size.height, Ribbon.height);
    expect(size.width, greaterThanOrEqualTo(180));
  });

  testWidgets('long titles shrink to fit instead of overflowing', (
    tester,
  ) async {
    await tester.pumpWidget(
      h.app(
        const Center(
          child: SizedBox(
            width: 200,
            child: Ribbon('A really very long potion shop title'),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(Ribbon)).width, 200);
  });

  testWidgets('stretches only the middle of the art', (tester) async {
    await tester.pumpWidget(h.app(const Center(child: Ribbon('Shop'))));
    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(Ribbon),
        matching: find.byType(DecoratedBox),
      ),
    );
    final image = (box.decoration as BoxDecoration).image!;
    expect(image.centerSlice, SurfaceArt.ribbonCenterSlice);
  });

  testWidgets('is a header for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(h.app(const Center(child: Ribbon('Settings'))));
    expect(
      tester.getSemantics(find.byType(Ribbon)),
      matchesSemantics(label: 'Settings', isHeader: true),
    );
    semantics.dispose();
  });
}
