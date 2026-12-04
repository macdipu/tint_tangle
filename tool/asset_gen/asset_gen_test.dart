// Generates every static image asset. Run: flutter test tool/asset_gen
//
// Deterministic: same code produces the same files. Never edit generated
// files by hand; change the painters and rerun.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/look/jar_spec.dart';
import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';

import 'art_kit.dart';
import 'painters/app_icon_painter.dart';
import 'painters/background_painter.dart';
import 'painters/bottle_painters.dart';
import 'painters/button_painters.dart';
import 'painters/flask_icon_painter.dart';
import 'painters/icon_painters.dart';
import 'painters/pedestal_painter.dart';

const _images = 'assets/images';
const _store = 'assets/store';
const _res = 'android/app/src/main/res';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bottles and pedestal', () async {
    await writePng(
      '$_images/bottles/bottle_back.png',
      design: BottleGeometry.designSize,
      paint: paintBottleBack,
    );
    await writePng(
      '$_images/bottles/bottle_front.png',
      design: BottleGeometry.designSize,
      paint: paintBottleFront,
    );
    for (final finish in shelfFinishes) {
      final name = finish == brassFinish ? '' : '_${finish.id}';
      await writePng(
        '$_images/bottles/pedestal$name.png',
        design: pedestalDesignSize,
        paint: (canvas, size) => paintPedestal(canvas, size, finish),
      );
    }
    // Every other jar: glass art named after its image keys.
    for (final jar in JarSpec.all.values) {
      if (jar == JarSpec.flask) continue;
      await writePng(
        '$_images/${jar.backKey}',
        design: jar.designSize,
        paint: (canvas, size) => paintBottleBack(canvas, size, jar),
      );
      await writePng(
        '$_images/${jar.frontKey}',
        design: jar.designSize,
        paint: (canvas, size) => paintBottleFront(canvas, size, jar),
      );
    }
  });

  test('backgrounds', () async {
    for (final theme in backgroundThemes) {
      await writePng(
        '$_images/backgrounds/bg_${theme.id}.png',
        design: backgroundDesignSize,
        paint: (canvas, size) => paintBackground(canvas, size, theme: theme),
      );
    }
  });

  test('ui buttons', () async {
    for (final e in buttonVariants.entries) {
      await writePng(
        '$_images/ui/${e.key}.png',
        design: buttonDesignSize,
        paint: e.value,
      );
    }
    for (final e in roundButtonVariants.entries) {
      await writePng(
        '$_images/ui/${e.key}.png',
        design: roundButtonDesignSize,
        paint: e.value,
      );
    }
  });

  test('icons', () async {
    for (final e in iconPainters.entries) {
      await writePng(
        '$_images/icons/${e.key}.png',
        design: iconDesignSize,
        paint: e.value,
      );
    }
    await writePng(
      '$_images/icons/icon_coin.png',
      design: iconDesignSize,
      paint: paintCoin,
    );
    await writePng(
      '$_images/icons/icon_star.png',
      design: iconDesignSize,
      paint: paintStarFilled,
    );
    await writePng(
      '$_images/icons/icon_star_empty.png',
      design: iconDesignSize,
      paint: paintStarEmpty,
    );
  });

  test('app icon and store graphics', () async {
    // flutter test has no app fonts, so load the bundled one from disk.
    final font = FontLoader(storeTitleFont)
      ..addFont(
        File('assets/fonts/Fredoka-Bold.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await font.load();
    await writePng(
      '$_store/play_icon_512.png',
      design: flaskIconDesignSize,
      out: const Size.square(512),
      paint: paintFlaskAppIcon,
    );
    await writePng(
      '$_store/feature_graphic_1024x500.png',
      design: featureGraphicDesignSize,
      paint: paintFeatureGraphic,
    );
    // Launcher icons for every Android density.
    const densities = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final e in densities.entries) {
      await writePng(
        '$_res/mipmap-${e.key}/ic_launcher.png',
        design: flaskIconDesignSize,
        out: Size.square(e.value.toDouble()),
        paint: paintFlaskAppIcon,
      );
      // Adaptive layers are 108 dp: 2.25x the 48 dp legacy icon.
      final layer = Size.square(e.value * 2.25);
      final layers = {
        'ic_launcher_foreground': paintIconForeground,
        'ic_launcher_background': paintIconBackground,
        'ic_launcher_monochrome': paintIconMonochrome,
      };
      for (final l in layers.entries) {
        await writePng(
          '$_res/mipmap-${e.key}/${l.key}.png',
          design: flaskIconDesignSize,
          out: layer,
          paint: l.value,
        );
      }
    }
    // Status bar icon for reminders: 24 dp, white on transparent (Android
    // tints it). The flask is cropped out of the 108 dp monochrome layer so
    // it fills the icon instead of sitting in the adaptive safe zone.
    for (final e in densities.entries) {
      final px = e.value / 2;
      await writePng(
        '$_res/drawable-${e.key}/ic_stat_flask.png',
        design: const Size.square(272),
        out: Size.square(px),
        paint: (canvas, size) {
          canvas
            ..save()
            ..translate(-80, -84);
          paintIconMonochrome(canvas, flaskIconDesignSize);
          canvas.restore();
        },
      );
    }
    // Splash mark: 288 dp at xxxhdpi (Android scales it for other densities).
    await writePng(
      '$_res/drawable-xxxhdpi/splash_icon.png',
      design: flaskIconDesignSize,
      out: const Size.square(1152),
      paint: paintIconForeground,
    );
    // Store preview of the new icon at launcher size, masked to a circle.
    await writePng(
      'build/icon_preview.png',
      design: flaskIconDesignSize,
      paint: (canvas, size) {
        canvas.clipPath(Path()..addOval(Offset.zero & size));
        paintIconBackground(canvas, size);
        paintIconForeground(canvas, size);
      },
    );
  });

  test('preview sheet (not shipped)', () async {
    const colors = TintPalette.liquid;
    final bottles = <List<Color>>[
      [colors[0], colors[1], colors[2], colors[3]],
      [colors[5], colors[5], colors[6], colors[7]],
      [colors[8], colors[9]],
      [],
    ];
    const w = 1080.0;
    const h = 1920.0;
    await writePng(
      'build/asset_preview/scene.png',
      design: const Size(w, h),
      paint: (canvas, size) {
        paintBackground(canvas, size);
        const scale = 0.78;
        for (var i = 0; i < bottles.length; i++) {
          final col = i % 2;
          final row = i ~/ 2;
          final bx = 190.0 + col * 440;
          final by = 420.0 + row * 560;
          // Pedestal anchored under the bottle base.
          canvas
            ..save()
            ..translate(bx, by)
            ..scale(scale)
            ..translate(-pedestalBottleAnchor.dx, -pedestalBottleAnchor.dy);
          paintPedestal(canvas, pedestalDesignSize);
          canvas.restore();
          // Bottle: base center (128, 612-14) lands on the pedestal anchor.
          canvas
            ..save()
            ..translate(bx, by)
            ..scale(scale)
            ..translate(
              -BottleGeometry.designSize.width / 2,
              -(BottleGeometry.bottom - 14),
            );
          paintBottleComposite(canvas, BottleGeometry.designSize, bottles[i]);
          canvas.restore();
        }
        // HUD samples.
        var x = 60.0;
        for (final name in [
          'button_green',
          'button_purple',
          'button_gold',
          'button_blue',
        ]) {
          canvas
            ..save()
            ..translate(x, 1560)
            ..scale(0.5);
          buttonVariants[name]!(canvas, buttonDesignSize);
          canvas.restore();
          x += 250;
        }
        var ix = 60.0;
        final round = roundButtonVariants.values.toList();
        final icons = iconPainters.values.toList();
        for (var i = 0; i < icons.length; i++) {
          canvas
            ..save()
            ..translate(ix, 1700)
            ..scale(0.78);
          round[i % round.length](canvas, roundButtonDesignSize);
          canvas
            ..translate(20, 14)
            ..scale(0.75);
          icons[i](canvas, iconDesignSize);
          canvas.restore();
          ix += 165;
        }
        // Coin and stars.
        for (final (i, p) in [
          paintCoin,
          paintStarFilled,
          paintStarEmpty,
        ].indexed) {
          canvas
            ..save()
            ..translate(840 + i * 80.0, 1530)
            ..scale(0.6);
          p(canvas, iconDesignSize);
          canvas.restore();
        }
      },
    );
  });
}
