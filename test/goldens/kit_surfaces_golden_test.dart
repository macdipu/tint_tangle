@Tags(['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/feedback/game_feedback_scope.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel_style.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_popup.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_sheet.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_icon.dart';
import 'package:tint_tangle/ui_kit/surfaces/ribbon.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_close_button.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

import '../ui_kit/surfaces/surfaces_harness.dart';

/// Goldens for the kit surfaces. Tagged `golden` (OS-dependent pixels):
/// run with `bash scripts/golden.sh`.
Future<void> _loadFont() async {
  final loader = FontLoader(GameFonts.family);
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/Fredoka-$w.ttf'));
  }
  await loader.load();
}

const _art = <String>[
  SurfaceArt.panelWood,
  SurfaceArt.panelBrass,
  SurfaceArt.ribbon,
  SurfaceArt.closeButton,
  SurfaceArt.toastAd,
  SurfaceArt.toastInfo,
  SurfaceArt.toastCoin,
];

// Asset images decode off the fake clock; load them for real first.
Future<void> _precache(WidgetTester tester) async {
  final context = tester.element(find.byType(GameFeedbackScope));
  await tester.runAsync(() async {
    for (final path in _art) {
      await precacheImage(AssetImage(path), context);
    }
  });
  await tester.pumpAndSettle();
}

Future<void> _pump(WidgetTester tester, Size size, Widget home) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    RepaintBoundary(
      child: SurfacesHarness().app(
        ColoredBox(
          color: GameColors.background,
          child: DefaultTextStyle(style: GameTextStyles.body, child: home),
        ),
      ),
    ),
  );
  await _precache(tester);
}

Future<void> _match(String name) => expectLater(
  find.byType(RepaintBoundary).first,
  matchesGoldenFile('kit_surfaces_$name.png'),
);

// A busy page, so the dim + blur behind popups shows in the golden.
Widget _page(void Function(BuildContext) open) => Builder(
  builder: (context) => GestureDetector(
    onTap: () => open(context),
    child: Column(
      children: [
        for (var i = 0; i < 12; i++)
          Container(
            height: 60,
            color: i.isEven ? GameColors.primary : GameColors.success,
            alignment: Alignment.center,
            child: Text('Row $i', style: GameTextStyles.heading),
          ),
      ],
    ),
  ),
);

void main() {
  setUpAll(_loadFont);

  testWidgets('panels', (tester) async {
    await _pump(
      tester,
      const Size(420, 560),
      const Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            GamePanel(
              style: GamePanelStyle.wood,
              title: 'Daily notes',
              child: Text('Parchment inside a wooden frame.'),
            ),
            GamePanel(
              child: SizedBox(
                width: 300,
                child: Text('Dark lab glass inside brass. No title.'),
              ),
            ),
            GamePanel(
              style: GamePanelStyle.wood,
              padding: EdgeInsets.zero,
              child: SizedBox(),
            ),
          ],
        ),
      ),
    );
    await _match('panels');
  });

  testWidgets('ribbon', (tester) async {
    await _pump(
      tester,
      const Size(420, 220),
      const Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Ribbon('Shop'),
          Ribbon('Level complete!'),
          SizedBox(width: 220, child: Ribbon('A very long chapter name')),
        ],
      ),
    );
    await _match('ribbon');
  });

  testWidgets('close button', (tester) async {
    await _pump(
      tester,
      const Size(120, 80),
      Center(child: SurfaceCloseButton(onPressed: () {})),
    );
    await _match('close_button');
  });

  testWidgets('popup', (tester) async {
    await _pump(
      tester,
      const Size(400, 720),
      _page(
        (context) => showGamePopup<void>(
          context,
          title: 'Out of moves?',
          child: const Text(
            'Undo a move, add a bottle or start the level again.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Row 3'));
    await _precache(tester);
    await _match('popup');
  });

  testWidgets('sheet', (tester) async {
    await _pump(
      tester,
      const Size(400, 720),
      _page(
        (context) => showGameSheet<void>(
          context,
          title: 'Paused',
          showClose: true,
          child: const SizedBox(
            height: 160,
            child: Center(child: Text('Resume  ·  Restart  ·  Menu')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Row 3'));
    await _precache(tester);
    await _match('sheet');
  });

  testWidgets('toast', (tester) async {
    await _pump(
      tester,
      const Size(420, 260),
      Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const GameToast(message: '+20 coins', icon: GameToastIcon.coin),
          const GameToast(message: 'Progress saved to the cloud'),
          GameToast(
            message: 'Not enough coins',
            icon: GameToastIcon.ad,
            actionLabel: 'Watch ad',
            onAction: () {},
          ),
        ],
      ),
    );
    await _match('toast');
  });
}
