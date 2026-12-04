import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/controls/progress_tube.dart';
import 'package:tint_tangle/ui_kit/controls/progress_tube_painter.dart';

import 'controls_harness.dart';

double _fill(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is ProgressTubePainter,
    ),
  );
  return (paint.painter! as ProgressTubePainter).value;
}

void main() {
  late ControlsHarness h;
  setUp(() => h = ControlsHarness());

  Widget tube(double v, {String? label, bool fillOnAppear = false}) => SizedBox(
    width: 240,
    child: ProgressTube(
      value: v,
      label: label,
      fillOnAppear: fillOnAppear,
      semanticLabel: 'Chapter progress',
    ),
  );

  testWidgets('clamps values to 0..1', (tester) async {
    await tester.pumpWidget(h.wrap(tube(1.7)));
    expect(_fill(tester), 1);
    await tester.pumpWidget(h.wrap(tube(-0.4)));
    await tester.pumpAndSettle();
    expect(_fill(tester), 0);
    await tester.pumpWidget(h.wrap(tube(double.nan)));
    await tester.pumpAndSettle();
    expect(_fill(tester), 0);
  });

  testWidgets('animates to a new target and settles', (tester) async {
    await tester.pumpWidget(h.wrap(tube(0.2)));
    expect(_fill(tester), 0.2);

    await tester.pumpWidget(h.wrap(tube(0.8)));
    await tester.pump(const Duration(milliseconds: 150));
    expect(_fill(tester), inExclusiveRange(0.2, 0.8));

    // The slosh settles too: no endless ticker left behind.
    await tester.pumpAndSettle();
    expect(_fill(tester), closeTo(0.8, 1e-9));
  });

  testWidgets('pours in from empty when it first appears', (tester) async {
    await tester.pumpWidget(h.wrap(tube(0.5, fillOnAppear: true)));
    expect(_fill(tester), 0);
    await tester.pumpAndSettle();
    expect(_fill(tester), closeTo(0.5, 1e-9));
  });

  testWidgets('reduced motion pours fast', (tester) async {
    await tester.pumpWidget(h.wrap(tube(0), reduceMotion: true));
    await tester.pumpWidget(h.wrap(tube(1), reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 220));
    expect(_fill(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('shows the label and announces it as the value', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(h.wrap(tube(0.6, label: '12/20')));
    expect(find.text('12/20'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(ProgressTube)),
      matchesSemantics(label: 'Chapter progress', value: '12/20'),
    );

    await tester.pumpWidget(h.wrap(tube(0.25)));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(ProgressTube)),
      matchesSemantics(label: 'Chapter progress', value: '25%'),
    );
    handle.dispose();
  });
}
