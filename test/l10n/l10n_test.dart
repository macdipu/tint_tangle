import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/l10n/l10n.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  test('placeholders and plurals fill in', () {
    expect(en.hudLevel(57), 'Level 57');
    expect(en.pauseSkipBody(1), endsWith('1 skip left today.'));
    expect(en.pauseSkipBody(2), endsWith('2 skips left today.'));
    expect(
      en.boardSemantics(12, 3),
      startsWith('Game board: 12 bottles, 3 finished.'),
    );
  });

  testWidgets('context.l10n falls back to English without delegates', (
    tester,
  ) async {
    late AppLocalizations seen;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          seen = context.l10n;
          return const SizedBox();
        },
      ),
    );
    expect(seen.restart, 'Restart');
  });

  testWidgets('the app delegates supply the same strings', (tester) async {
    late AppLocalizations seen;
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('en'),
        delegates: AppLocalizations.localizationsDelegates,
        child: Builder(
          builder: (context) {
            seen = context.l10n;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen.winNext, 'Next');
  });
}
