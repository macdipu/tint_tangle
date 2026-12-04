import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';

Future<bool> _reducedUnder(
  WidgetTester tester, {
  bool? scope,
  bool platform = false,
}) async {
  late bool reduced;
  Widget child = Builder(
    builder: (context) {
      reduced = GameMotion.reduced(context);
      return const SizedBox();
    },
  );
  if (scope != null) child = GameMotionScope(reduceMotion: scope, child: child);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: platform),
      child: child,
    ),
  );
  return reduced;
}

void main() {
  testWidgets('full motion by default', (tester) async {
    expect(await _reducedUnder(tester), isFalse);
    expect(await _reducedUnder(tester, scope: false), isFalse);
  });

  testWidgets('the Reduce motion setting reduces motion', (tester) async {
    expect(await _reducedUnder(tester, scope: true), isTrue);
  });

  testWidgets('the platform flag reduces motion too', (tester) async {
    expect(await _reducedUnder(tester, platform: true), isTrue);
  });

  testWidgets('reduced durations are shorter', (tester) async {
    late Duration d;
    await tester.pumpWidget(
      GameMotionScope(
        reduceMotion: true,
        child: Builder(
          builder: (context) {
            d = GameMotion.duration(context, const Duration(seconds: 1));
            return const SizedBox();
          },
        ),
      ),
    );
    expect(d, lessThan(const Duration(seconds: 1)));
  });
}
