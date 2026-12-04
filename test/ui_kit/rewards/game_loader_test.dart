import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/rewards/game_loader.dart';

import 'rewards_harness.dart';

void main() {
  testWidgets('reads the label and the tip', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      rewardsHarness(child: const GameLoader(tip: 'Stir gently.')),
    );
    expect(find.text('Stir gently.'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Loading. Stir gently.')),
      matchesSemantics(label: 'Loading. Stir gently.', isLiveRegion: true),
    );
    semantics.dispose();
  });

  testWidgets('bubbles keep moving', (tester) async {
    await tester.pumpWidget(rewardsHarness(child: const GameLoader()));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('reduced motion: still bubbles, no frames', (tester) async {
    await tester.pumpWidget(
      rewardsHarness(reduced: true, child: const GameLoader()),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
