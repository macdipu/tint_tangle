import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/screen/game_ui_scale.dart';

void main() {
  test('phones stay at 1, tablets grow up to the cap', () {
    expect(GameUiScale.factorFor(const Size(412, 915)), 1);
    expect(GameUiScale.factorFor(const Size(600, 960)), closeTo(1.395, 0.01));
    expect(GameUiScale.factorFor(const Size(1024, 1366)), 1.6);
  });

  Future<(Size, int Function())> pump(WidgetTester tester, Size screen) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late Size seen;
    var taps = 0;
    await tester.pumpWidget(
      MediaQuery.fromView(
        view: tester.view,
        child: GameUiScale(
          child: Builder(
            builder: (context) {
              seen = MediaQuery.sizeOf(context);
              return Directionality(
                textDirection: TextDirection.ltr,
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => taps++,
                    child: const SizedBox(
                      key: Key('target'),
                      width: 100,
                      height: 100,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    return (seen, () => taps);
  }

  testWidgets('a tablet lays out a phone-sized canvas, scaled up', (
    tester,
  ) async {
    final (seen, taps) = await pump(tester, const Size(800, 1280));
    expect(seen.width, closeTo(500, 0.01));
    expect(seen.height, closeTo(800, 0.01));

    // The 100 x 100 box is drawn 160 x 160 in the bottom-right corner.
    final rect = tester.getRect(find.byKey(const Key('target')));
    expect(rect.width, closeTo(160, 0.01));
    expect(rect.bottomRight, const Offset(800, 1280));

    // Taps land where it is drawn, not where it was laid out.
    await tester.tapAt(const Offset(800 - 20, 1280 - 20));
    expect(taps(), 1);
    await tester.tapAt(const Offset(800 - 150, 1280 - 150));
    expect(taps(), 2);
    await tester.tapAt(const Offset(800 - 170, 1280 - 20));
    expect(taps(), 2);
  });

  testWidgets('a phone passes through untouched', (tester) async {
    final (seen, _) = await pump(tester, const Size(412, 915));
    expect(seen, const Size(412, 915));
    expect(tester.getRect(find.byKey(const Key('target'))).width, 100);
  });
}
