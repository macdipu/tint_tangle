import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/game/view/game_page.dart';
import 'package:tint_tangle/features/game/widgets/game_load_error_view.dart';
import 'package:tint_tangle/features/game/widgets/game_loading_view.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

import 'game_harness.dart';

/// Level source that never answers, so the page stays on its loader.
class _PendingLevels implements LevelRepository {
  @override
  Future<LevelData> load(int level) => Completer<LevelData>().future;
}

final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

void main() {
  testWidgets('a bubbling flask with a tip while the level loads', (
    tester,
  ) async {
    final h = GameHarness();
    addTearDown(h.dispose);
    await tester.pumpWidget(
      RepositoryProvider<LevelRepository>.value(
        value: _PendingLevels(),
        child: h.wrap(const GamePage(level: 3)),
      ),
    );
    await tester.pump();
    expect(find.byType(GameLoader), findsOneWidget);
    expect(find.text(GameLoadingView.tips(_l10n)[3]), findsOneWidget);
  });

  testWidgets('a failed load shows a friendly panel with a way out', (
    tester,
  ) async {
    final h = GameHarness();
    addTearDown(h.dispose);
    var menus = 0;
    await tester.pumpWidget(
      h.wrap(GameLoadErrorView(error: 'broken pack', onMenu: () => menus++)),
    );
    expect(find.widgetWithText(Ribbon, 'Oops!'), findsOneWidget);
    await tester.tap(find.widgetWithText(GameButton, 'Menu'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(menus, 1);
  });
}
