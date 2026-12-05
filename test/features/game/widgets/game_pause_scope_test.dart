import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/game_pause_scope.dart';
import 'package:tint_tangle/features/game/widgets/pause_sheet.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

void main() {
  late GameHarness h;
  late int menus;
  late List<bool> paused;

  setUp(() {
    h = GameHarness();
    menus = 0;
    paused = [];
  });

  tearDown(() => h.dispose());

  Future<void> pump(
    WidgetTester tester, {
    SkipOffer? skip,
    VoidCallback? onSkip,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      h.wrap(
        GamePauseScope(
          onMenu: () => menus++,
          onPausedChanged: paused.add,
          skipOffer: () => skip,
          onSkip: onSkip,
          builder: (context, pause) => Center(
            child: GameButton(label: 'Pause me', onPressed: pause),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Pause me'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Ribbon, 'Paused'), findsOneWidget);
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(GameButton, label).last);
    await tester.pumpAndSettle();
  }

  /// One legal pour so a restart has something to undo.
  Future<void> pourOnce(WidgetTester tester) async {
    h.bloc!
      ..add(const BottleTapped(0))
      ..add(const BottleTapped(2))
      ..add(const PourAnimationFinished());
    await tester.pumpAndSettle();
    expect(h.bloc!.state.moves, 1);
  }

  testWidgets('no skip button unless one is offered', (tester) async {
    await pump(tester);
    await openSheet(tester);
    expect(find.text('Skip level'), findsNothing);
  });

  testWidgets('Skip level asks first, then skips', (tester) async {
    var skips = 0;
    await pump(tester, skip: (price: 500, left: 2), onSkip: () => skips++);
    await openSheet(tester);
    await tester.ensureVisible(find.text('Skip level'));
    await tapButton(tester, 'Skip level');
    expect(find.textContaining('2 skips left today'), findsOneWidget);
    await tapButton(tester, 'Keep playing');
    expect(skips, 0);
    await tapButton(tester, 'Skip level');
    await tapButton(tester, 'Skip');
    expect(skips, 1);
  });

  testWidgets('Resume closes the sheet and tells the game loop', (
    tester,
  ) async {
    await pump(tester);
    await openSheet(tester);
    expect(paused, [true]);

    await tapButton(tester, 'Resume');
    expect(find.widgetWithText(Ribbon, 'Paused'), findsNothing);
    expect(paused, [true, false]);
    expect(menus, 0);
  });

  testWidgets('Restart asks first; Keep playing changes nothing', (
    tester,
  ) async {
    await pump(tester);
    await pourOnce(tester);
    await openSheet(tester);

    await tapButton(tester, 'Restart');
    expect(find.widgetWithText(Ribbon, 'Restart?'), findsOneWidget);
    await tapButton(tester, 'Keep playing');
    expect(find.widgetWithText(Ribbon, 'Restart?'), findsNothing);
    // Still paused, attempt kept.
    expect(find.widgetWithText(Ribbon, 'Paused'), findsOneWidget);
    expect(h.bloc!.state.moves, 1);
  });

  testWidgets('confirmed Restart restarts the level', (tester) async {
    await pump(tester);
    await pourOnce(tester);
    await openSheet(tester);

    await tapButton(tester, 'Restart');
    await tapButton(tester, 'Restart');
    expect(find.widgetWithText(Ribbon, 'Paused'), findsNothing);
    expect(h.bloc!.state.moves, 0);
  });

  testWidgets('Menu leaves through onMenu', (tester) async {
    await pump(tester);
    await openSheet(tester);
    await tapButton(tester, 'Menu');
    expect(menus, 1);
  });

  testWidgets('sound and music switches change the settings', (tester) async {
    await pump(tester);
    await openSheet(tester);

    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(h.settings.state.musicOn, isFalse);
    await tester.tap(find.text('Sound'));
    await tester.pumpAndSettle();
    expect(h.settings.state.soundOn, isFalse);
  });

  testWidgets('Android back opens the sheet, a second back resumes', (
    tester,
  ) async {
    await pump(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Ribbon, 'Paused'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Ribbon, 'Paused'), findsNothing);
    expect(paused, [true, false]);
    expect(menus, 0);
  });
}
