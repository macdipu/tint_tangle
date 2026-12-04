@Tags(['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/ui_kit/controls/game_tabs.dart';
import 'package:tint_tangle/ui_kit/controls/game_toggle.dart';
import 'package:tint_tangle/ui_kit/controls/game_toggle_row.dart';
import 'package:tint_tangle/ui_kit/controls/progress_tube.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';

import '../ui_kit/controls/controls_harness.dart';

/// Goldens for the kit controls. Tagged `golden` (OS-dependent pixels): run
/// with `bash scripts/golden.sh`.
Future<void> _loadFont() async {
  final loader = FontLoader(GameFonts.family);
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/Fredoka-$w.ttf'));
  }
  await loader.load();
}

Future<void> _golden(
  WidgetTester tester,
  String name,
  Size size,
  Widget child,
) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ControlsHarness().wrap(
      RepaintBoundary(
        child: Container(
          width: size.width,
          height: size.height,
          color: GameColors.background,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(12),
          child: child,
        ),
      ),
    ),
  );
  // Asset images decode off the fake clock; load them for real first.
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = element.widget as Image;
      await precacheImage(image.image, element);
    }
  });
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('kit_controls_$name.png'),
  );
}

void main() {
  setUpAll(_loadFont);

  testWidgets('toggle on, off, disabled and rows', (tester) async {
    await _golden(
      tester,
      'toggle',
      const Size(360, 300),
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GameToggle(value: false, onChanged: (_) {}),
              GameToggle(value: true, onChanged: (_) {}),
              const GameToggle(value: true, onChanged: null),
            ],
          ),
          const SizedBox(height: 16),
          GameToggleRow(label: 'Sound', value: true, onChanged: (_) {}),
          GameToggleRow(label: 'Music', value: false, onChanged: (_) {}),
          GameToggleRow(
            label: 'Colour-blind',
            value: true,
            liquid: TintPalette.liquid[5],
            onChanged: (_) {},
          ),
        ],
      ),
    );
  });

  testWidgets('tabs: selected in a short and a scrolling strip', (
    tester,
  ) async {
    await _golden(
      tester,
      'tabs',
      const Size(420, 240),
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameTabs(
            labels: const ['Chapter 1', 'Chapter 2', 'Chapter 3'],
            selectedIndex: 1,
            onSelected: (_) {},
          ),
          const SizedBox(height: 12),
          GameTabs(
            labels: const [
              'Bottles',
              'Liquids',
              'Backdrops',
              'Pedestals',
              'Familiars',
              'Corks',
              'Trails',
              'Bundles',
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ],
      ),
    );
  });

  testWidgets('progress tube at 0, 0.5 and 1', (tester) async {
    await _golden(
      tester,
      'progress_tube',
      const Size(320, 220),
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ProgressTube(value: 0, label: '0/20'),
          const SizedBox(height: 16),
          ProgressTube(
            value: 0.5,
            label: '10/20',
            color: TintPalette.liquid[1],
          ),
          const SizedBox(height: 16),
          ProgressTube(value: 1, color: TintPalette.liquid[7], height: 36),
          const SizedBox(height: 16),
          ProgressTube(value: 0.3, color: TintPalette.liquid[5], height: 18),
        ],
      ),
    );
  });
}
