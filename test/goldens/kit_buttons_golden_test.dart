@Tags(['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button_variant.dart';
import 'package:tint_tangle/ui_kit/buttons/round_icon_button.dart';
import 'package:tint_tangle/ui_kit/tags/ad_badge.dart';
import 'package:tint_tangle/ui_kit/tags/game_badge.dart';
import 'package:tint_tangle/ui_kit/tags/lock_overlay.dart';
import 'package:tint_tangle/ui_kit/tags/price_tag.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';

import '../ui_kit/buttons/kit_harness.dart';

/// Goldens for the kit buttons and tags. Tagged `golden` (OS-dependent
/// pixels): run with `bash scripts/golden.sh`.
Future<void> _loadFont() async {
  final loader = FontLoader(GameFonts.family);
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/Fredoka-$w.ttf'));
  }
  await loader.load();
}

Future<void> _golden(
  WidgetTester tester,
  String name,
  Size size,
  Widget child,
) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    KitHarness().wrap(
      RepaintBoundary(
        child: Container(
          width: size.width,
          height: size.height,
          color: GameColors.background,
          alignment: Alignment.center,
          child: child,
        ),
      ),
    ),
  );
  // Asset images decode off the fake clock; load them for real first.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('kit_buttons_$name.png'),
  );
}

void main() {
  setUpAll(_loadFont);

  testWidgets('game button', (tester) async {
    await _golden(
      tester,
      'game_button',
      const Size(480, 400),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.center,
        children: [
          GameButton(label: 'Play', icon: 'icon_play', onPressed: () {}),
          GameButton(
            label: 'Levels',
            variant: GameButtonVariant.secondary,
            onPressed: () {},
          ),
          GameButton(
            label: 'Undo',
            variant: GameButtonVariant.info,
            onPressed: () {},
          ),
          GameButton(
            label: 'Quit',
            variant: GameButtonVariant.danger,
            onPressed: () {},
          ),
          GameButton(
            label: 'x2',
            variant: GameButtonVariant.gold,
            adBadge: true,
            onPressed: () {},
          ),
          GameButton(label: 'Hint', price: 50, onPressed: () {}),
          GameButton(
            label: 'Bottle',
            price: 500,
            canAfford: false,
            variant: GameButtonVariant.secondary,
            onPressed: () {},
          ),
          const GameButton(label: 'Locked', onPressed: null),
        ],
      ),
    );
  });

  testWidgets('round icon button', (tester) async {
    await _golden(
      tester,
      'round_icon_button',
      const Size(320, 100),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          RoundIconButton(icon: 'icon_settings', onPressed: () {}),
          RoundIconButton(icon: 'icon_undo', badge: '3', onPressed: () {}),
          RoundIconButton(
            icon: 'icon_hint',
            base: 'round_gold',
            badge: '50',
            onPressed: () {},
          ),
          const RoundIconButton(
            icon: 'icon_add_bottle',
            base: 'round_green',
            onPressed: null,
          ),
        ],
      ),
    );
  });

  testWidgets('badges', (tester) async {
    await _golden(
      tester,
      'badges',
      const Size(240, 60),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const GameBadge(text: 'NEW'),
          GameBadge.count(7),
          GameBadge.count(120, color: GameColors.primary),
          const AdBadge(),
        ],
      ),
    );
  });

  testWidgets('price tag', (tester) async {
    await _golden(
      tester,
      'price_tag',
      const Size(220, 60),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          PriceTag(amount: 250, size: 24),
          PriceTag(amount: 1200, canAfford: false, size: 24),
        ],
      ),
    );
  });

  testWidgets('lock overlay', (tester) async {
    await _golden(
      tester,
      'lock_overlay',
      const Size(260, 140),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          LockOverlay(
            reason: 'Level 20',
            child: Container(
              width: 100,
              height: 110,
              decoration: BoxDecoration(
                color: GameColors.info,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          LockOverlay(
            child: Container(
              width: 100,
              height: 110,
              decoration: BoxDecoration(
                color: GameColors.success,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  });
}
