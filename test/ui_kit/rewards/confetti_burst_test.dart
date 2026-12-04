import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/rewards/confetti_burst.dart';

import 'rewards_harness.dart';

void main() {
  Finder paint() => find.descendant(
    of: find.byType(ConfettiBurst),
    matching: find.byType(CustomPaint),
  );

  testWidgets('falls once, then stops asking for frames', (tester) async {
    await tester.pumpWidget(rewardsHarness(child: const ConfettiBurst()));
    expect(paint(), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(ConfettiBurst.duration);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('taps go through to what is underneath', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      rewardsHarness(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
              ),
            ),
            const Positioned.fill(child: ConfettiBurst()),
          ],
        ),
      ),
    );
    await tester.tapAt(const Offset(100, 100));
    expect(taps, 1);
    await tester.pump(ConfettiBurst.duration);
  });

  testWidgets('reduced motion: nothing drawn, no frames', (tester) async {
    await tester.pumpWidget(
      rewardsHarness(reduced: true, child: const ConfettiBurst()),
    );
    expect(paint(), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
