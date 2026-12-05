@Tags(['golden'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/lock_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/plug_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/symbol_renderer.dart';

import '../../tool/asset_gen/painters/background_painter.dart';
import '../../tool/asset_gen/painters/bottle_painters.dart';
import '../../tool/asset_gen/painters/button_painters.dart';
import '../../tool/asset_gen/painters/icon_painters.dart';
import '../../tool/asset_gen/painters/pedestal_painter.dart';

/// Visual regression tests for the generated art.
///
/// Pixel output can differ slightly between operating systems, so these are
/// tagged `golden` and skipped by CI and the default check. Run on the machine
/// that created them: `bash scripts/golden.sh` (add `--update` to accept
/// intentional changes).
class _Painter extends CustomPainter {
  const new(this.paintFn, this.design);

  final void Function(Canvas, Size) paintFn;
  final Size design;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / design.width, size.height / design.height);
    paintFn(canvas, design);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Future<void> _golden(
  WidgetTester tester,
  String name,
  void Function(Canvas, Size) paint,
  Size design,
  Size out,
) async {
  await tester.binding.setSurfaceSize(out);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        child: SizedBox.fromSize(
          size: out,
          child: CustomPaint(painter: _Painter(paint, design)),
        ),
      ),
    ),
  );
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('$name.png'),
  );
}

void main() {
  const colors = TintPalette.liquid;

  testWidgets('bottle composite', (tester) async {
    await _golden(
      tester,
      'bottle_composite',
      (c, s) => paintBottleComposite(c, s, [
        colors[0],
        colors[1],
        colors[2],
        colors[3],
      ]),
      BottleGeometry.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('bottle with covered layers', (tester) async {
    const jar = JarSpec.flask;
    final liquid = const GlossyLiquid().createRenderer(jar);
    final marks = SymbolRenderer();
    final layers = LiquidLayer.fromColors([
      TintPalette.mystery,
      TintPalette.mystery,
      colors[4],
      colors[2],
    ]);
    await _golden(
      tester,
      'bottle_covered',
      (c, s) {
        paintBottleBack(c, s);
        liquid.paint(c, layers);
        paintBottleFront(c, s);
        marks.paint(c, layers, coveredOnly: true);
      },
      jar.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('locked bottle', (tester) async {
    const jar = JarSpec.flask;
    final liquid = const GlossyLiquid().createRenderer(jar);
    final lock = LockRenderer();
    final layers = LiquidLayer.fromColors([
      colors[1],
      colors[3],
      colors[2],
      colors[3],
    ]);
    await _golden(
      tester,
      'bottle_locked',
      (c, s) {
        paintBottleBack(c, s);
        liquid.paint(c, layers);
        paintBottleFront(c, s);
        lock.paint(c, colors[0]);
      },
      jar.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('small bottle', (tester) async {
    const jar = JarSpec.flask;
    final liquid = const GlossyLiquid().createRenderer(jar);
    final plug = PlugRenderer();
    final layers = LiquidLayer.fromColors([colors[5], colors[5], colors[0]]);
    await _golden(
      tester,
      'bottle_small',
      (c, s) {
        paintBottleBack(c, s);
        liquid.paint(c, layers);
        plug.paint(c);
        paintBottleFront(c, s);
      },
      jar.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('bottle empty', (tester) async {
    await _golden(
      tester,
      'bottle_empty',
      (c, s) => paintBottleComposite(c, s, const []),
      BottleGeometry.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('apothecary jar with velvet liquid and wax seal', (tester) async {
    const jar = JarSpec.apothecary;
    final velvet = const VelvetLiquid().createRenderer(jar);
    await _golden(
      tester,
      'jar_apothecary',
      (c, s) {
        paintBottleBack(c, s, jar);
        velvet.paint(c, [
          for (final k in [0, 1, 2, 3]) LiquidLayer(colors[k], 1),
        ]);
        paintBottleFront(c, s, jar);
        const WaxSeal().paint(c, jar);
      },
      jar.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('stone pedestal', (tester) async {
    await _golden(
      tester,
      'pedestal_stone',
      (c, s) => paintPedestal(c, s, stoneFinish),
      pedestalDesignSize,
      const Size(150, 70),
    );
  });

  testWidgets('library background', (tester) async {
    await _golden(
      tester,
      'background_library',
      (c, s) => paintBackground(
        c,
        s,
        theme: backgroundThemes.firstWhere((t) => t.id == 'library'),
      ),
      backgroundDesignSize,
      const Size(270, 480),
    );
  });

  testWidgets('round flask with luminous liquid and glass stopper', (
    tester,
  ) async {
    const jar = JarSpec.round;
    final liquid = const LuminousLiquid().createRenderer(jar);
    await _golden(
      tester,
      'jar_round',
      (c, s) {
        paintBottleBack(c, s, jar);
        liquid.paint(c, [
          for (final k in [0, 1, 2, 3]) LiquidLayer(colors[k], 1),
        ]);
        paintBottleFront(c, s, jar);
        const GlassStopper().paint(c, jar);
      },
      jar.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('test tube with glossy liquid and gold cap', (tester) async {
    const jar = JarSpec.tube;
    final liquid = const GlossyLiquid().createRenderer(jar);
    await _golden(
      tester,
      'jar_tube',
      (c, s) {
        paintBottleBack(c, s, jar);
        liquid.paint(c, [
          for (final k in [0, 1, 2, 3]) LiquidLayer(colors[k], 1),
        ]);
        paintBottleFront(c, s, jar);
        const GoldCap().paint(c, jar);
      },
      jar.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('fizz bottle with crown cap', (tester) async {
    const jar = JarSpec.fizz;
    final liquid = const GlossyLiquid().createRenderer(jar);
    await _golden(
      tester,
      'jar_fizz',
      (c, s) {
        paintBottleBack(c, s, jar);
        liquid.paint(c, [
          for (final k in [0, 1, 2, 3]) LiquidLayer(colors[k], 1),
        ]);
        paintBottleFront(c, s, jar);
        const CrownCap.red().paint(c, jar);
      },
      jar.designSize,
      const Size(128, 320),
    );
  });

  testWidgets('wood pedestal', (tester) async {
    await _golden(
      tester,
      'pedestal_wood',
      (c, s) => paintPedestal(c, s, woodFinish),
      pedestalDesignSize,
      const Size(150, 70),
    );
  });

  testWidgets('jade pedestal', (tester) async {
    await _golden(
      tester,
      'pedestal_jade',
      (c, s) => paintPedestal(c, s, jadeFinish),
      pedestalDesignSize,
      const Size(150, 70),
    );
  });

  testWidgets('crystal cave background', (tester) async {
    await _golden(
      tester,
      'background_cave',
      (c, s) => paintBackground(
        c,
        s,
        theme: backgroundThemes.firstWhere((t) => t.id == 'cave'),
      ),
      backgroundDesignSize,
      const Size(270, 480),
    );
  });

  testWidgets('pedestal', (tester) async {
    await _golden(
      tester,
      'pedestal',
      paintPedestal,
      pedestalDesignSize,
      const Size(150, 70),
    );
  });

  testWidgets('background', (tester) async {
    await _golden(
      tester,
      'background',
      paintBackground,
      backgroundDesignSize,
      const Size(270, 480),
    );
  });

  testWidgets('button green', (tester) async {
    await _golden(
      tester,
      'button_green',
      buttonVariants['button_green']!,
      buttonDesignSize,
      const Size(240, 84),
    );
  });

  testWidgets('coin and stars', (tester) async {
    await _golden(
      tester,
      'coin',
      paintCoin,
      iconDesignSize,
      const Size(64, 64),
    );
    await _golden(
      tester,
      'star',
      paintStarFilled,
      iconDesignSize,
      const Size(64, 64),
    );
  });
}
