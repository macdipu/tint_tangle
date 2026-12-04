import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_close_button.dart';

import 'surfaces_harness.dart';

void main() {
  testWidgets('tap: sound + haptic and one callback', (tester) async {
    final h = SurfacesHarness();
    var closed = 0;
    await tester.pumpWidget(
      h.app(Center(child: SurfaceCloseButton(onPressed: () => closed++))),
    );
    await tester.tap(find.byType(SurfaceCloseButton));
    await tester.pumpAndSettle();
    expect(closed, 1);
    expect(h.taps, 1);
  });

  testWidgets('presses down while held', (tester) async {
    final h = SurfacesHarness();
    await tester.pumpWidget(
      h.app(Center(child: SurfaceCloseButton(onPressed: () {}))),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SurfaceCloseButton)),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.92,
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets('is a labelled button for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      SurfacesHarness().app(
        Center(child: SurfaceCloseButton(onPressed: () {})),
      ),
    );
    expect(
      tester.getSemantics(find.byType(SurfaceCloseButton)),
      matchesSemantics(label: 'Close', isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });
}
