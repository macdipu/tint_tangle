import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_host.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_icon.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_request.dart';

import 'surfaces_harness.dart';

void main() {
  late SurfacesHarness h;
  late BuildContext pageContext;

  setUp(() => h = SurfacesHarness());

  Widget page() => Builder(
    builder: (context) {
      pageContext = context;
      return const SizedBox.expand();
    },
  );

  Future<void> pumpHost(WidgetTester tester, {Widget? child}) =>
      tester.pumpWidget(h.app(GameToastHost(child: child ?? page())));

  testWidgets('without a host, show returns false and does nothing', (
    tester,
  ) async {
    await tester.pumpWidget(h.app(page()));
    expect(GameToast.show(pageContext, message: 'hi'), isFalse);
    await tester.pump();
    expect(find.byType(GameToast), findsNothing);
  });

  testWidgets('drops in under the HUD and hides after 2.5 s', (tester) async {
    await pumpHost(tester);
    expect(
      GameToast.show(
        pageContext,
        message: '+20 coins',
        icon: GameToastIcon.coin,
      ),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.text('+20 coins'), findsOneWidget);
    final rect = tester.getRect(find.byType(GameToast));
    expect(rect.top, greaterThanOrEqualTo(GameToastHost.defaultTopInset));
    // Stays in the top third: never over the board centre.
    final screen = tester.getSize(find.byType(GameToastHost));
    expect(rect.bottom, lessThan(screen.height / 3));

    await tester.pump(GameToastRequest.shortDuration);
    await tester.pumpAndSettle();
    expect(find.byType(GameToast), findsNothing);
  });

  testWidgets('respects the top safe area', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 90);
    addTearDown(tester.view.reset);
    await pumpHost(tester);
    GameToast.show(pageContext, message: 'notch');
    await tester.pumpAndSettle();
    final top = tester.getRect(find.byType(GameToast)).top;
    expect(
      top,
      greaterThanOrEqualTo(
        90 / tester.view.devicePixelRatio + GameToastHost.defaultTopInset,
      ),
    );
  });

  testWidgets('newest replaces the current one', (tester) async {
    await pumpHost(tester);
    GameToast.show(pageContext, message: 'first');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    GameToast.show(pageContext, message: 'second');
    await tester.pumpAndSettle();
    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);
    // The timer restarted for the new toast.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('second'), findsOneWidget);
    await tester.pump(GameToastRequest.shortDuration);
    await tester.pumpAndSettle();
    expect(find.byType(GameToast), findsNothing);
  });

  testWidgets('action: sound + haptic, runs once, hides the toast', (
    tester,
  ) async {
    await pumpHost(tester);
    var watched = 0;
    GameToast.show(
      pageContext,
      message: 'Not enough coins',
      icon: GameToastIcon.ad,
      actionLabel: 'Watch ad',
      onAction: () => watched++,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Watch ad'));
    await tester.pumpAndSettle();
    expect(watched, 1);
    expect(h.taps, 1);
    expect(find.byType(GameToast), findsNothing);
  });

  testWidgets('action is skipped when the page that showed it is gone', (
    tester,
  ) async {
    var showPage = true;
    late StateSetter setOuter;
    await pumpHost(
      tester,
      child: StatefulBuilder(
        builder: (context, setState) {
          setOuter = setState;
          return showPage ? page() : const SizedBox.expand();
        },
      ),
    );
    var watched = 0;
    GameToast.show(
      pageContext,
      message: 'Not enough coins',
      actionLabel: 'Watch ad',
      onAction: () => watched++,
    );
    await tester.pumpAndSettle();
    setOuter(() => showPage = false);
    await tester.pump();
    await tester.tap(find.text('Watch ad'));
    await tester.pumpAndSettle();
    expect(watched, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('host disposed while a toast is visible: no errors', (
    tester,
  ) async {
    await pumpHost(tester);
    GameToast.show(pageContext, message: 'bye');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('taps outside the toast reach the page below', (tester) async {
    var pageTaps = 0;
    await pumpHost(
      tester,
      child: Builder(
        builder: (context) {
          pageContext = context;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => pageTaps++,
            child: const SizedBox.expand(),
          );
        },
      ),
    );
    GameToast.show(pageContext, message: 'hello');
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 500));
    await tester.tapAt(const Offset(5, 5));
    expect(pageTaps, 2);
  });

  testWidgets('is a live region for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpHost(tester);
    GameToast.show(pageContext, message: 'Saved');
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(GameToast)),
      matchesSemantics(label: 'Saved', isLiveRegion: true),
    );
    semantics.dispose();
  });
}
