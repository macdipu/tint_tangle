import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_backdrop.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_sheet.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_close_button.dart';

import 'surfaces_harness.dart';

void main() {
  late SurfacesHarness h;

  setUp(() => h = SurfacesHarness());

  Future<void> open(
    WidgetTester tester, {
    bool dismissible = true,
    bool showClose = false,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      h.app(
        Builder(
          builder: (context) => Center(
            child: GestureDetector(
              onTap: () => showGameSheet<void>(
                context,
                title: 'Paused',
                dismissible: dismissible,
                showClose: showClose,
                child: const Text('Resume'),
              ),
              child: const Text('page'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('page'));
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('docks to the bottom over a backdrop', (tester) async {
    await open(tester);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.byType(GameBackdrop), findsOneWidget);
    final screen = tester.getRect(find.byType(GameBackdrop));
    final sheet = tester.getRect(find.byType(GameSheet));
    expect(sheet.bottom, closeTo(screen.bottom, 1));
  });

  testWidgets('slides up from below and bounces past its rest spot', (
    tester,
  ) async {
    await open(tester, settle: false);
    await tester.pump();
    final screenBottom = tester.getRect(find.byType(GameBackdrop)).bottom;
    expect(
      tester.getRect(find.byType(GameSheet)).top,
      greaterThan(screenBottom - 1),
    );

    await tester.pumpAndSettle();
    final rest = tester.getRect(find.byType(GameSheet)).top;

    // Reopen and catch the overshoot.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('page'));
    await tester.pump();
    var highest = double.infinity;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 10));
      final top = tester.getRect(find.byType(GameSheet)).top;
      if (top < highest) highest = top;
    }
    expect(highest, lessThan(rest));
  });

  testWidgets('Android back closes it', (tester) async {
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GameSheet), findsNothing);
  });

  testWidgets('tap above it closes it when dismissible', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(GameSheet), findsNothing);
  });

  testWidgets('not dismissible keeps it on back', (tester) async {
    await open(tester, dismissible: false);
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(GameSheet), findsOneWidget);
  });

  testWidgets('optional X closes it with sound + haptic', (tester) async {
    await open(tester, showClose: true);
    await tester.tap(find.byType(SurfaceCloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(GameSheet), findsNothing);
    expect(h.taps, 1);
  });

  testWidgets('stays above the system gesture bar', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    await open(tester);
    final screen = tester.getRect(find.byType(GameBackdrop));
    final sheet = tester.getRect(find.byType(GameSheet));
    final panelBottom = tester
        .getRect(
          find
              .descendant(
                of: find.byType(GameSheet),
                matching: find.byType(DecoratedBox),
              )
              .first,
        )
        .bottom;
    expect(sheet.bottom, closeTo(screen.bottom, 1));
    expect(
      panelBottom,
      lessThanOrEqualTo(screen.bottom - 48 / tester.view.devicePixelRatio),
    );
  });
}
