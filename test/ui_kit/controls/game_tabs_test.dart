import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/ui_kit/controls/game_tabs.dart';

import 'controls_harness.dart';

class _Host extends StatefulWidget {
  const _Host({required this.labels, this.calls});

  final List<String> labels;
  final List<int>? calls;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  var _index = 0;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 360,
    child: GameTabs(
      labels: widget.labels,
      selectedIndex: _index,
      onSelected: (i) {
        widget.calls?.add(i);
        setState(() => _index = i);
      },
    ),
  );
}

const _store = [
  'Bottles',
  'Liquids',
  'Backdrops',
  'Pedestals',
  'Familiars',
  'Corks',
  'Trails',
  'Bundles',
];

void main() {
  late ControlsHarness h;
  setUp(() => h = ControlsHarness());

  testWidgets('tapping a tab selects it once with feedback', (tester) async {
    final calls = <int>[];
    await tester.pumpWidget(
      h.wrap(
        _Host(labels: const ['Bottles', 'Liquids', 'Rooms'], calls: calls),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Liquids'));
    await tester.pumpAndSettle();
    expect(calls, [1]);
    expect(h.feedbackCount, 1);

    // Tapping the selected tab still answers but does not reselect.
    await tester.tap(find.text('Liquids'));
    await tester.pumpAndSettle();
    expect(calls, [1]);
    expect(h.feedbackCount, 2);
  });

  testWidgets('announces selected state', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      h.wrap(const _Host(labels: ['Bottles', 'Liquids'])),
    );
    await tester.pumpAndSettle();

    SemanticsNode node(String label) => tester.getSemantics(
      find
          .ancestor(of: find.text(label), matching: find.byType(Semantics))
          .first,
    );

    expect(
      node('Bottles'),
      matchesSemantics(
        label: 'Bottles',
        hint: 'Tab 1 of 2',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    expect(
      node('Liquids'),
      matchesSemantics(
        label: 'Liquids',
        hint: 'Tab 2 of 2',
        isButton: true,
        hasSelectedState: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );

    await tester.tap(find.text('Liquids'));
    await tester.pumpAndSettle();
    expect(
      node('Liquids'),
      matchesSemantics(
        label: 'Liquids',
        hint: 'Tab 2 of 2',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('scrolls when many tabs and keeps the selected one in view', (
    tester,
  ) async {
    final calls = <int>[];
    await tester.pumpWidget(h.wrap(_Host(labels: _store, calls: calls)));
    await tester.pumpAndSettle();

    final strip = tester.getRect(find.byType(GameTabs));
    expect(tester.getRect(find.text('Bundles')).left, greaterThan(strip.right));

    await tester.drag(find.byType(GameTabs), const Offset(-1200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bundles'));
    await tester.pumpAndSettle();
    expect(calls, [7]);

    final bundles = tester.getRect(find.text('Bundles'));
    expect(bundles.left, greaterThanOrEqualTo(strip.left));
    expect(bundles.right, lessThanOrEqualTo(strip.right));
  });
}
