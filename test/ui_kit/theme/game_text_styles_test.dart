import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/theme/game_colors.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';
import 'package:tint_tangle/ui_kit/theme/game_text_styles.dart';

void main() {
  group('GameTextStyles', () {
    const all = {
      'title': GameTextStyles.title,
      'heading': GameTextStyles.heading,
      'button': GameTextStyles.button,
      'body': GameTextStyles.body,
      'caption': GameTextStyles.caption,
      'counter': GameTextStyles.counter,
      'badge': GameTextStyles.badge,
    };

    test('all styles use the game font', () {
      all.forEach((name, style) {
        expect(style.fontFamily, GameFonts.family, reason: name);
      });
    });

    test('title has an outline on every side and a drop shadow', () {
      final shadows = GameTextStyles.title.shadows!;
      final outline = shadows.where((s) => s.color == GameColors.outline);
      final dx = outline.map((s) => s.offset.dx.sign).toSet();
      final dy = outline.map((s) => s.offset.dy.sign).toSet();
      expect(dx, containsAll(<double>[-1, 1]));
      expect(dy, containsAll(<double>[-1, 1]));
      expect(
        shadows.any((s) => s.color == GameColors.shadow && s.blurRadius > 0),
        isTrue,
      );
    });

    test('counters use tabular figures so counting up does not jitter', () {
      expect(
        GameTextStyles.counter.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    testWidgets('title renders inside the app', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Text('Level complete!', style: GameTextStyles.title),
        ),
      );
      final text = tester.widget<Text>(find.text('Level complete!'));
      expect(text.style?.shadows, isNotEmpty);
      expect(text.style?.fontFamily, GameFonts.family);
    });
  });
}
