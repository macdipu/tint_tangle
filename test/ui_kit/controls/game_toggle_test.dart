import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/controls/game_toggle.dart';
import 'package:tint_tangle/ui_kit/controls/game_toggle_row.dart';
import 'package:tint_tangle/ui_kit/controls/toggle_vial_painter.dart';

import 'controls_harness.dart';

/// Holds the toggle state like a settings screen would.
class _Host extends StatefulWidget {
  const _Host({this.calls, this.row = false});

  final List<bool>? calls;
  final bool row;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  var _on = false;

  void _changed(bool v) {
    widget.calls?.add(v);
    setState(() => _on = v);
  }

  @override
  Widget build(BuildContext context) => widget.row
      ? SizedBox(
          width: 320,
          child: GameToggleRow(label: 'Sound', value: _on, onChanged: _changed),
        )
      : GameToggle(value: _on, onChanged: _changed, semanticLabel: 'Music');
}

double _fill(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is ToggleVialPainter,
    ),
  );
  return (paint.painter! as ToggleVialPainter).value;
}

void main() {
  late ControlsHarness h;
  setUp(() => h = ControlsHarness());

  testWidgets('one tap flips once, calls onChanged once, gives feedback', (
    tester,
  ) async {
    final calls = <bool>[];
    await tester.pumpWidget(h.wrap(_Host(calls: calls)));

    await tester.tap(find.byType(GameToggle));
    await tester.pumpAndSettle();
    expect(calls, [true]);
    expect(h.feedbackCount, 1);
    expect(h.audio.played, [Sfx.button]);

    await tester.tap(find.byType(GameToggle));
    await tester.pumpAndSettle();
    expect(calls, [true, false]);
    expect(h.feedbackCount, 2);
  });

  testWidgets('fills when on and drains when off, animated', (tester) async {
    await tester.pumpWidget(h.wrap(const _Host()));
    expect(_fill(tester), 0);

    await tester.tap(find.byType(GameToggle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_fill(tester), inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(_fill(tester), 1);

    await tester.tap(find.byType(GameToggle));
    await tester.pumpAndSettle();
    expect(_fill(tester), 0);
  });

  testWidgets('reduced motion shortens the pour', (tester) async {
    await tester.pumpWidget(h.wrap(const _Host(), reduceMotion: true));
    await tester.tap(find.byType(GameToggle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(_fill(tester), 1);
  });

  testWidgets('semantics expose toggled state and label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(h.wrap(const _Host()));

    expect(
      tester.getSemantics(find.byType(GameToggle)),
      matchesSemantics(
        label: 'Music',
        hasToggledState: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(find.byType(GameToggle));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(GameToggle)),
      matchesSemantics(
        label: 'Music',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('disabled toggle ignores taps and stays silent', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      h.wrap(const GameToggle(value: true, onChanged: null)),
    );
    await tester.tap(find.byType(GameToggle));
    await tester.pumpAndSettle();
    expect(h.feedbackCount, 0);
    expect(
      tester.getSemantics(find.byType(GameToggle)),
      matchesSemantics(
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
      ),
    );
    handle.dispose();
  });

  group('GameToggleRow', () {
    testWidgets('tapping the label flips the toggle once', (tester) async {
      final calls = <bool>[];
      await tester.pumpWidget(h.wrap(_Host(calls: calls, row: true)));

      await tester.tap(find.text('Sound'));
      await tester.pumpAndSettle();
      expect(calls, [true]);
      expect(h.feedbackCount, 1);

      await tester.tap(find.byType(GameToggle));
      await tester.pumpAndSettle();
      expect(calls, [true, false]);
      expect(h.feedbackCount, 2);
    });

    testWidgets('reads as one toggled node with the label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(h.wrap(const _Host(row: true)));
      await tester.tap(find.text('Sound'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(GameToggleRow)),
        matchesSemantics(
          label: 'Sound',
          hasToggledState: true,
          isToggled: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });
}
