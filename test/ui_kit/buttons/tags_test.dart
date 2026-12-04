import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/tags/ad_badge.dart';
import 'package:tint_tangle/ui_kit/tags/game_badge.dart';
import 'package:tint_tangle/ui_kit/tags/lock_overlay.dart';
import 'package:tint_tangle/ui_kit/tags/price_tag.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';

import 'kit_harness.dart';

void main() {
  late KitHarness kit;
  setUp(() => kit = KitHarness());

  group('GameBadge', () {
    testWidgets('shows text with a semantics label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(kit.wrap(const GameBadge(text: 'NEW')));
      expect(find.text('NEW'), findsOneWidget);
      expect(find.bySemanticsLabel('NEW'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('count caps at 99+', (tester) async {
      await tester.pumpWidget(kit.wrap(GameBadge.count(250)));
      expect(find.text('99+'), findsOneWidget);
    });
  });

  group('PriceTag', () {
    Color numberColor(WidgetTester tester) =>
        tester.widget<Text>(find.text('120')).style!.color!;

    testWidgets('affordable: white number, coins label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(kit.wrap(const PriceTag(amount: 120)));
      expect(numberColor(tester), GameColors.textPrimary);
      expect(find.bySemanticsLabel('120 coins'), findsOneWidget);
      handle.dispose();
    });

    testWidgets("can't afford: red number, says so", (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        kit.wrap(const PriceTag(amount: 120, canAfford: false)),
      );
      expect(numberColor(tester), GameColors.danger);
      expect(find.bySemanticsLabel('120 coins, not enough'), findsOneWidget);
      handle.dispose();
    });
  });

  group('AdBadge', () {
    testWidgets('shows AD with a semantics label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(kit.wrap(const AdBadge()));
      expect(find.text('AD'), findsOneWidget);
      expect(find.bySemanticsLabel('Watch an ad'), findsOneWidget);
      handle.dispose();
    });
  });

  group('LockOverlay', () {
    Widget tappable(VoidCallback onTap) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox(width: 100, height: 100),
    );

    testWidgets('locked: blocks taps, shows padlock and reason', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        kit.wrap(
          LockOverlay(reason: 'Level 20', child: tappable(() => taps++)),
        ),
      );
      await tester.tap(find.byType(LockOverlay), warnIfMissed: false);
      expect(taps, 0);
      expect(find.text('Level 20'), findsOneWidget);
      expect(
        find.image(const AssetImage(LockOverlay.padlockAsset)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Locked, Level 20'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('unlocked: child works and no padlock', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        kit.wrap(LockOverlay(locked: false, child: tappable(() => taps++))),
      );
      await tester.tap(find.byType(LockOverlay));
      expect(taps, 1);
      expect(
        find.image(const AssetImage(LockOverlay.padlockAsset)),
        findsNothing,
      );
    });
  });
}
