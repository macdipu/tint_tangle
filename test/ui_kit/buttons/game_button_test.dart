import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button.dart';
import 'package:tint_tangle/ui_kit/buttons/game_button_variant.dart';
import 'package:tint_tangle/ui_kit/tags/ad_badge.dart';
import 'package:tint_tangle/ui_kit/tags/price_tag.dart';

import 'kit_harness.dart';

void main() {
  late KitHarness kit;
  setUp(() => kit = KitHarness());

  double scaleOf(WidgetTester tester) => tester
      .widget<ScaleTransition>(
        find
            .ancestor(
              of: find.text('Play'),
              matching: find.byType(ScaleTransition),
            )
            .first,
      )
      .scale
      .value;

  testWidgets('tap gives feedback once and calls back once', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      kit.wrap(GameButton(label: 'Play', onPressed: () => calls++)),
    );
    await tester.tap(find.byType(GameButton));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(kit.feedbackCount, 1);
    expect(kit.audio.played, [Sfx.button]);
  });

  testWidgets('disabled: desaturated, no feedback, no callback', (
    tester,
  ) async {
    await tester.pumpWidget(
      kit.wrap(const GameButton(label: 'Play', onPressed: null)),
    );
    expect(find.byType(ColorFiltered), findsOneWidget);
    await tester.tap(find.byType(GameButton), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(kit.feedbackCount, 0);
  });

  testWidgets('enabled is not desaturated', (tester) async {
    await tester.pumpWidget(
      kit.wrap(GameButton(label: 'Play', onPressed: () {})),
    );
    expect(find.byType(ColorFiltered), findsNothing);
  });

  testWidgets('semantics: button with label, price and ad', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      kit.wrap(
        GameButton(label: 'Hint', price: 50, adBadge: true, onPressed: () {}),
      ),
    );
    expect(
      tester.getSemantics(find.byType(GameButton)),
      matchesSemantics(
        label: 'Hint, 50 coins, watch an ad',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('semantics tap action runs the button', (tester) async {
    final handle = tester.ensureSemantics();
    var calls = 0;
    await tester.pumpWidget(
      kit.wrap(GameButton(label: 'Play', onPressed: () => calls++)),
    );
    tester.semantics.tap(find.semantics.byLabel('Play'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(kit.feedbackCount, 1);
    handle.dispose();
  });

  testWidgets('shows icon, price tag and ad badge', (tester) async {
    await tester.pumpWidget(
      kit.wrap(
        GameButton(
          label: 'Bottle',
          icon: 'icon_add_bottle',
          price: 100,
          canAfford: false,
          adBadge: true,
          variant: GameButtonVariant.danger,
          onPressed: () {},
        ),
      ),
    );
    expect(find.byType(PriceTag), findsOneWidget);
    expect(find.byType(AdBadge), findsOneWidget);
    expect(tester.widget<PriceTag>(find.byType(PriceTag)).canAfford, isFalse);
    expect(
      find.image(const AssetImage('assets/images/kit/button_red.png')),
      findsOneWidget,
    );
  });

  testWidgets('busy guard ignores taps until the future completes', (
    tester,
  ) async {
    var calls = 0;
    var done = Completer<void>();
    await tester.pumpWidget(
      kit.wrap(
        GameButton(
          label: 'Play',
          onPressed: () {
            calls++;
            return done.future;
          },
        ),
      ),
    );
    await tester.tap(find.byType(GameButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(GameButton), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(kit.feedbackCount, 1);
    expect(
      tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity,
      lessThan(1),
    );

    done.complete();
    await tester.pumpAndSettle();
    done = Completer<void>()..complete();
    await tester.tap(find.byType(GameButton));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(kit.feedbackCount, 2);
  });

  testWidgets('press sinks to 0.92 and springs back on release', (
    tester,
  ) async {
    await tester.pumpWidget(
      kit.wrap(GameButton(label: 'Play', onPressed: () {})),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(GameButton)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(scaleOf(tester), closeTo(0.92, 0.001));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(scaleOf(tester), closeTo(1, 0.01));
  });

  testWidgets('reduced motion still presses and calls back', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      kit.wrap(
        GameButton(label: 'Play', onPressed: () => calls++),
        reduceMotion: true,
      ),
    );
    await tester.tap(find.byType(GameButton));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(scaleOf(tester), closeTo(1, 0.001));
  });
}
