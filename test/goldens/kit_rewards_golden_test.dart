@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/rewards/coin_counter.dart';
import 'package:tint_tangle/ui_kit/rewards/confetti_burst.dart';
import 'package:tint_tangle/ui_kit/rewards/game_loader.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_burst.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';
import 'package:tint_tangle/ui_kit/rewards/star_counter.dart';
import 'package:tint_tangle/ui_kit/rewards/streak_flame.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';

import '../ui_kit/rewards/rewards_harness.dart';

/// Static frames of the rewards kit on the lab background. Reduced motion
/// freezes flicker and bubbles, so frames are stable. Run with
/// `bash scripts/golden.sh` on the machine that made them.
Future<void> _loadFont() async {
  final loader = FontLoader(GameFonts.family);
  for (final w in ['Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/Fredoka-$w.ttf'));
  }
  await loader.load();
}

Future<void> _precacheImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pump();
}

Future<void> _golden(
  WidgetTester tester,
  String name,
  Widget child, {
  Size size = const Size(240, 120),
  bool reduced = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    RepaintBoundary(
      child: ColoredBox(
        color: GameColors.background,
        child: rewardsHarness(reduced: reduced, child: child),
      ),
    ),
  );
  await _precacheImages(tester);
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('kit_rewards_$name.png'),
  );
}

void main() {
  setUpAll(_loadFont);

  testWidgets('coin and star counters', (tester) async {
    await _golden(
      tester,
      'counters',
      const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CoinCounter(value: 1250),
          SizedBox(height: 12),
          StarCounter(value: 42),
        ],
      ),
    );
  });

  testWidgets('streak flame lit and out', (tester) async {
    await _golden(
      tester,
      'streak_flame',
      const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StreakFlame(days: 7),
          SizedBox(width: 24),
          StreakFlame(days: 0),
        ],
      ),
    );
  });

  testWidgets('game loader with tip', (tester) async {
    await _golden(
      tester,
      'loader',
      const GameLoader(tip: 'Tip: an empty flask is your best friend.'),
      size: const Size(300, 220),
    );
  });

  testWidgets('confetti mid-fall', (tester) async {
    const size = Size(300, 400);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      RepaintBoundary(
        child: ColoredBox(
          color: GameColors.background,
          child: rewardsHarness(child: const ConfettiBurst()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('kit_rewards_confetti.png'),
    );
    await tester.pump(ConfettiBurst.duration);
  });

  testWidgets('reward burst mid-flight', (tester) async {
    final launcher = GlobalKey();
    const size = Size(300, 400);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      RepaintBoundary(
        child: ColoredBox(
          color: GameColors.background,
          child: rewardsHarness(
            child: SizedBox.fromSize(
              size: size,
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  const CoinCounter(value: 100),
                  const Spacer(),
                  SizedBox(key: launcher, width: 10, height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    unawaited(
      RewardBurst.show(
        launcher.currentContext!,
        kind: RewardKind.coin,
        amount: 10,
        from: const Rect.fromLTWH(110, 300, 80, 60),
      ),
    );
    await tester.pump();
    await _precacheImages(tester);
    await tester.pump(const Duration(milliseconds: 520));
    await _precacheImages(tester);
    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('kit_rewards_burst.png'),
    );
    await tester.pumpAndSettle();
  });
}
