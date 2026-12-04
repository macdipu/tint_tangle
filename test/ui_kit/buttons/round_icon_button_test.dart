import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/buttons/round_icon_button.dart';
import 'package:tint_tangle/ui_kit/tags/game_badge.dart';

import 'kit_harness.dart';

void main() {
  late KitHarness kit;
  setUp(() => kit = KitHarness());

  testWidgets('tap gives feedback once and calls back once', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      kit.wrap(RoundIconButton(icon: 'icon_undo', onPressed: () => calls++)),
    );
    await tester.tap(find.byType(RoundIconButton));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(kit.feedbackCount, 1);
  });

  testWidgets('disabled: desaturated, no feedback', (tester) async {
    await tester.pumpWidget(
      kit.wrap(const RoundIconButton(icon: 'icon_undo', onPressed: null)),
    );
    expect(find.byType(ColorFiltered), findsOneWidget);
    await tester.tap(find.byType(RoundIconButton), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(kit.feedbackCount, 0);
  });

  testWidgets('semantics label comes from the icon name and badge', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      kit.wrap(
        RoundIconButton(icon: 'icon_add_bottle', badge: '3', onPressed: () {}),
      ),
    );
    expect(
      tester.getSemantics(find.byType(RoundIconButton)),
      matchesSemantics(
        label: 'add bottle, 3',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    expect(find.byType(GameBadge), findsOneWidget);
    handle.dispose();
  });

  testWidgets('explicit semantic label wins', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      kit.wrap(
        RoundIconButton(
          icon: 'icon_settings',
          semanticLabel: 'Pause',
          onPressed: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('Pause'), findsOneWidget);
    handle.dispose();
  });
}
