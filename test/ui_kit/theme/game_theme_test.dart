import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/ui_kit/theme/game_fonts.dart';
import 'package:tint_tangle/ui_kit/theme/game_theme.dart';

void main() {
  group('GameTheme', () {
    testWidgets('plain Text uses the game font, not Roboto', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: GameTheme.build(),
          home: const Scaffold(body: Text('Brew')),
        ),
      );

      final style = DefaultTextStyle.of(tester.element(find.text('Brew')));
      expect(style.style.fontFamily, GameFonts.family);
    });

    test('every text theme slot uses the game font', () {
      final theme = GameTheme.build();
      final t = theme.textTheme;
      final styles = <TextStyle?>[
        t.displayLarge,
        t.displayMedium,
        t.displaySmall,
        t.headlineLarge,
        t.headlineMedium,
        t.headlineSmall,
        t.titleLarge,
        t.titleMedium,
        t.titleSmall,
        t.bodyLarge,
        t.bodyMedium,
        t.bodySmall,
        t.labelLarge,
        t.labelMedium,
        t.labelSmall,
      ];
      for (final style in styles) {
        expect(style?.fontFamily, GameFonts.family);
      }
      expect(theme.primaryTextTheme.bodyMedium?.fontFamily, GameFonts.family);
    });
  });
}
