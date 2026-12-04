import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_backdrop.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_popup.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_close_button.dart';

import 'surfaces_harness.dart';

void main() {
  late SurfacesHarness h;
  late Future<String?> result;

  setUp(() => h = SurfacesHarness());

  // The popup opens from a page inside go_router, as in the app.
  Future<void> open(
    WidgetTester tester, {
    bool dismissible = true,
    String? title = 'Out of moves?',
    bool settle = true,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Center(
            child: GestureDetector(
              onTap: () => result = showGamePopup<String>(
                context,
                title: title,
                dismissible: dismissible,
                child: Builder(
                  builder: (context) => GestureDetector(
                    onTap: () => Navigator.of(context).pop('undo'),
                    child: const Text('Undo'),
                  ),
                ),
              ),
              child: const Text('page'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      GameFeedbackScope(
        feedback: h.feedback,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.text('page'));
    if (settle) await tester.pumpAndSettle();
  }

  testWidgets('opens with ribbon title, backdrop and close X', (tester) async {
    await open(tester);
    expect(find.text('Out of moves?'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.byType(GameBackdrop), findsOneWidget);
    expect(find.byType(SurfaceCloseButton), findsOneWidget);
  });

  testWidgets('pops in: 0.8 → overshoot → 1.0', (tester) async {
    await open(tester);
    // Close, then reopen and sample the pop-in frame by frame.
    Navigator.of(tester.element(find.text('Undo'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('page'));
    await tester.pump();
    double scale() => tester
        .widget<ScaleTransition>(
          find
              .descendant(
                of: find.byType(GamePopup),
                matching: find.byType(ScaleTransition),
              )
              .first,
        )
        .scale
        .value;
    expect(scale(), closeTo(0.8, 0.001));
    await tester.pump(GamePopup.popDuration * 0.6);
    expect(scale(), greaterThan(1));
    await tester.pumpAndSettle();
    expect(scale(), 1);
  });

  testWidgets('reduce motion shortens the pop', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await open(tester, settle: false);
    await tester.pump();
    await tester.pump(GamePopup.popDuration * 0.35);
    final scale = tester
        .widget<ScaleTransition>(
          find
              .descendant(
                of: find.byType(GamePopup),
                matching: find.byType(ScaleTransition),
              )
              .first,
        )
        .scale
        .value;
    expect(scale, 1);
  });

  testWidgets('close X: sound + haptic, closes with null', (tester) async {
    await open(tester);
    await tester.tap(find.byType(SurfaceCloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(GamePopup), findsNothing);
    expect(await result, isNull);
    expect(h.taps, 1);
  });

  testWidgets('returns the value it was popped with', (tester) async {
    await open(tester);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await result, 'undo');
  });

  testWidgets('Android back closes it and keeps the page', (tester) async {
    await open(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GamePopup), findsNothing);
    expect(find.text('page'), findsOneWidget);
  });

  testWidgets('tap outside closes it', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(GamePopup), findsNothing);
  });

  testWidgets('not dismissible: no X, back and outside taps keep it', (
    tester,
  ) async {
    await open(tester, dismissible: false);
    expect(find.byType(SurfaceCloseButton), findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GamePopup), findsOneWidget);
  });

  testWidgets('X still sits on the frame without a title', (tester) async {
    await open(tester, title: null);
    final x = tester.getRect(find.byType(SurfaceCloseButton));
    final popup = tester.getRect(find.byType(GamePopup));
    expect(x.top, lessThan(popup.top + 10));
    expect(x.right, greaterThan(popup.right - 10));
  });
}
