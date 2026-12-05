import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/features/profile/profile_stats.dart';
import 'package:tint_tangle/features/profile/view/profile_view.dart';

void main() {
  Future<void> pump(WidgetTester tester, ProfileStats stats) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: ProfileView(stats: stats)));
  }

  testWidgets('shows the numbers and chapter mastery', (tester) async {
    await pump(
      tester,
      const ProfileStats(
        cleared: 21,
        stars: 62,
        achievements: 2,
        chapters: [
          ChapterMastery(index: 0, stars: 60, cleared: 20),
          ChapterMastery(index: 1, stars: 2, cleared: 1),
        ],
      ),
    );
    expect(find.text('21'), findsOneWidget);
    expect(find.text('62'), findsOneWidget);
    expect(find.text('2/9'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Levels 21-40'), 200);
    expect(find.text('Levels 1-20'), findsOneWidget);
    expect(find.text('Mastered'), findsOneWidget);
    expect(find.text('60/60'), findsOneWidget);
    expect(find.text('2/60'), findsOneWidget);
  });

  testWidgets('a new player is told how to start mastery', (tester) async {
    await pump(tester, const ProfileStats());
    await tester.scrollUntilVisible(
      find.text('Clear a level to start your first chapter.'),
      200,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileView(
          stats: ProfileStats(
            coinsEarned: 1234567,
            chapters: [
              for (var i = 0; i < 15; i++)
                ChapterMastery(index: i, stars: 60, cleared: 20),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
