import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_panel_style.dart';
import 'package:tint_tangle/ui_kit/surfaces/ribbon.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';

import 'surfaces_harness.dart';

void main() {
  final h = SurfacesHarness();

  Widget panel(GamePanel p) => h.app(Center(child: p));

  DecorationImage art(WidgetTester tester) =>
      (tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(GamePanel),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration)
          .image!;

  testWidgets('shows its child over 9-sliced art', (tester) async {
    await tester.pumpWidget(panel(const GamePanel(child: Text('inside'))));
    expect(find.text('inside'), findsOneWidget);
    final image = art(tester);
    expect(image.centerSlice, SurfaceArt.panelCenterSlice);
    expect(image.scale, SurfaceArt.pixelRatio);
    expect((image.image as AssetImage).assetName, SurfaceArt.panelBrass);
    expect(find.byType(Ribbon), findsNothing);
  });

  testWidgets('wood style uses wood art and dark ink text', (tester) async {
    await tester.pumpWidget(
      panel(const GamePanel(style: GamePanelStyle.wood, child: Text('note'))),
    );
    expect((art(tester).image as AssetImage).assetName, SurfaceArt.panelWood);
    final style = DefaultTextStyle.of(tester.element(find.text('note'))).style;
    expect(style.color, GamePanelStyle.wood.textColor);
  });

  testWidgets('title puts a ribbon above the frame', (tester) async {
    await tester.pumpWidget(
      panel(const GamePanel(title: 'Treasure', child: Text('inside'))),
    );
    expect(find.byType(Ribbon), findsOneWidget);
    expect(find.text('Treasure'), findsOneWidget);
    final ribbonTop = tester.getTopLeft(find.byType(Ribbon)).dy;
    final inside = tester.getTopLeft(find.text('inside')).dy;
    expect(ribbonTop, lessThan(inside));
    // Content clears the ribbon.
    expect(
      inside,
      greaterThan(tester.getBottomLeft(find.byType(Ribbon)).dy - 20),
    );
  });

  testWidgets('never shrinks below its 9-slice corners', (tester) async {
    await tester.pumpWidget(
      panel(const GamePanel(padding: EdgeInsets.zero, child: SizedBox())),
    );
    final size = tester.getSize(find.byType(GamePanel));
    expect(size.width, greaterThanOrEqualTo(GamePanel.minSize));
    expect(size.height, greaterThanOrEqualTo(GamePanel.minSize));
  });

  testWidgets('stretches to a big size without errors', (tester) async {
    await tester.pumpWidget(
      panel(const GamePanel(child: SizedBox(width: 300, height: 500))),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('has a semantics container with its label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      panel(const GamePanel(semanticsLabel: 'Rewards', child: Text('x'))),
    );
    expect(find.bySemanticsLabel(RegExp('^Rewards')), findsOneWidget);
    semantics.dispose();
  });
}
