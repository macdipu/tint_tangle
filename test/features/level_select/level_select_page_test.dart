import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/level_select/view/level_select_page.dart';
import 'package:tint_tangle/features/level_select/widgets/chapter_layout.dart';
import 'package:tint_tangle/features/level_select/widgets/chapter_shelf.dart';
import 'package:tint_tangle/features/level_select/widgets/glow_pulse.dart';
import 'package:tint_tangle/features/level_select/widgets/level_tile.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/services/haptics/haptics_service.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

Finder tileOf(int level) => find.byKey(ValueKey('level-$level'));

LevelTile tileWidget(WidgetTester tester, int level) =>
    tester.widget<LevelTile>(tileOf(level));

class _Harness {
  final opened = <int>[];
  int backs = 0;

  Future<void> pump(
    WidgetTester tester,
    Map<int, int> stars, {
    bool reduceMotion = true,
  }) async {
    tester.view
      ..physicalSize = const Size(400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeProgressRepository()..stars.addAll(stars);
    final progress = ProgressCubit(repo);
    await progress.load();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(FakeSettingsRepository())),
          BlocProvider.value(value: progress),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(400, 800),
              disableAnimations: reduceMotion,
            ),
            child: GameFeedbackScope(
              feedback: GameFeedback(
                audio: NoopAudioService(),
                haptics: FakeHapticsService(),
                soundOn: () => true,
                vibrationOn: () => true,
              ),
              child: LevelSelectPage(
                onOpenLevel: opened.add,
                onBack: () => backs++,
              ),
            ),
          ),
        ),
      ),
    );
    // Let the chapter tubes pour; the glow pulse is still under reduced
    // motion so this settles.
    await tester.pump(const Duration(seconds: 1));
  }
}

Map<int, int> finished(int upTo, {int stars = 3}) => {
  for (var l = 1; l <= upTo; l++) l: stars,
};

void main() {
  test('layout: bosses every 10th level, chapters of 20', () {
    expect(ChapterLayout.isBoss(10), isTrue);
    expect(ChapterLayout.isBoss(20), isTrue);
    expect(ChapterLayout.isBoss(9), isFalse);
    expect(ChapterLayout.chapterCount(300), 15);
    expect(ChapterLayout.chapterOf(20), 0);
    expect(ChapterLayout.chapterOf(21), 1);
  });

  testWidgets('first chapter: ribbon, unlocked, current and locked tiles', (
    tester,
  ) async {
    final h = _Harness();
    await h.pump(tester, {1: 3, 2: 2});

    expect(find.text('Levels'), findsOneWidget);
    expect(find.text('Chapter 1'), findsOneWidget);
    expect(tileWidget(tester, 1).unlocked, isTrue);
    expect(tileWidget(tester, 3).current, isTrue);
    expect(tileWidget(tester, 3).unlocked, isTrue);
    expect(tileWidget(tester, 4).unlocked, isFalse);
    // Only open levels are tappable.
    expect(
      find.descendant(of: tileOf(4), matching: find.byType(GamePressable)),
      findsNothing,
    );
    expect(
      find.descendant(of: tileOf(1), matching: find.byType(GamePressable)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tileOf(3), matching: find.byType(GlowPulse)),
      findsOneWidget,
    );
    // Chapter tube shows 5 of 60 stars; top bar shows the total.
    expect(find.text('5/60'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(StarCounter), matching: find.text('5')),
      findsOneWidget,
    );
  });

  testWidgets('stars under finished levels', (tester) async {
    final h = _Harness();
    await h.pump(tester, {1: 3, 2: 1});

    Finder starImages(int level, String asset) => find.descendant(
      of: tileOf(level),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == asset,
      ),
    );
    expect(starImages(1, RewardArt.star), findsNWidgets(3));
    expect(starImages(2, RewardArt.star), findsNWidgets(1));
    expect(starImages(2, LevelTile.starEmptyAsset), findsNWidgets(2));
    // The open, unfinished level has no star strip.
    expect(starImages(3, RewardArt.star), findsNothing);
    expect(starImages(3, LevelTile.starEmptyAsset), findsNothing);
  });

  testWidgets('tapping an open level opens it; locked does nothing', (
    tester,
  ) async {
    final h = _Harness();
    await h.pump(tester, {1: 3});

    await tester.tap(tileOf(2));
    await tester.pump(const Duration(milliseconds: 400));
    expect(h.opened, [2]);

    await tester.tap(tileOf(5), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));
    expect(h.opened, [2]);

    await tester.tap(find.byType(GameBackButton));
    await tester.pump(const Duration(milliseconds: 400));
    expect(h.backs, 1);
  });

  testWidgets('boss tile is bigger than its neighbours', (tester) async {
    final h = _Harness();
    await h.pump(tester, const {});

    final boss = tester.getSize(tileOf(10));
    final normal = tester.getSize(tileOf(9));
    expect(tileWidget(tester, 10).boss, isTrue);
    expect(tileWidget(tester, 9).boss, isFalse);
    expect(boss.height, greaterThan(normal.height));
  });

  testWidgets('opens scrolled to the chapter of the current level', (
    tester,
  ) async {
    final h = _Harness();
    await h.pump(tester, finished(146));

    // Level 147 sits in chapter 8, far below the first screen.
    expect(find.text('Chapter 1'), findsNothing);
    expect(find.text('Chapter 8'), findsOneWidget);
    expect(tileWidget(tester, 147).current, isTrue);
    final rect = tester.getRect(tileOf(147));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(800));
    // Lazy list: far chapters are not built.
    expect(find.byType(ChapterShelf), findsAtLeastNWidgets(1));
    expect(find.text('Chapter 1'), findsNothing);
    expect(find.text('Chapter 15'), findsNothing);
  });

  testWidgets('last level current stays in range at the end of the list', (
    tester,
  ) async {
    final h = _Harness();
    await h.pump(tester, finished(299));

    final rect = tester.getRect(tileOf(300));
    expect(rect.bottom, lessThanOrEqualTo(800));
    expect(tileWidget(tester, 300).boss, isTrue);
  });

  testWidgets('current level glow pulses when motion is allowed', (
    tester,
  ) async {
    final h = _Harness();
    await h.pump(tester, {1: 3}, reduceMotion: false);
    // A repeating pulse never settles, so just make sure frames keep coming.
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pump(GlowPulse.period);
    expect(tester.takeException(), isNull);
  });
}
