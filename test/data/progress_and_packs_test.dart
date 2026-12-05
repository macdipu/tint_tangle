import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';

class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProgressCubit', () {
    test('starts at level 1 and unlocks one level at a time', () async {
      final cubit = ProgressCubit(FakeProgressRepository());
      await cubit.load();
      expect(cubit.state.nextLevel, 1);
      expect(cubit.state.isUnlocked(1), isTrue);
      expect(cubit.state.isUnlocked(2), isFalse);

      await cubit.levelCompleted(1, 3);
      expect(cubit.state.nextLevel, 2);
      expect(cubit.state.isUnlocked(2), isTrue);
      expect(cubit.state.totalStars, 3);
    });

    test('keeps the best star count', () async {
      final cubit = ProgressCubit(FakeProgressRepository());
      await cubit.levelCompleted(1, 3);
      await cubit.levelCompleted(1, 1);
      expect(cubit.state.stars[1], 3);
    });
  });

  group('PrefsProgressRepository', () {
    test('round-trips stars and never lowers them', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = PrefsProgressRepository(
        BlobStore(await SharedPreferences.getInstance()),
      );
      await repo.saveStars(1, 2);
      await repo.saveStars(2, 3);
      await repo.saveStars(1, 1);
      expect(await repo.loadStars(), {1: 2, 2: 3});
    });
  });

  group('PackLevelRepository', () {
    final repo = PackLevelRepository(bundle: _FileBundle());

    test('bundles 300 valid, unsolved, solvable-looking levels', () async {
      for (var n = 1; n <= 300; n++) {
        final level = await repo.load(n);
        expect(level.number, n);
        expect(level.par, greaterThan(0));
        expect(level.board.isWon, isFalse, reason: 'level $n starts solved');
        final tutorial = TutorialLevels.board(n);
        if (tutorial != null) {
          expect(level.board, tutorial, reason: 'level $n');
          continue;
        }
        final params = LevelCurve.paramsFor(n);
        expect(level.board.bottleCount, params.bottleCount, reason: 'level $n');
        expect(
          const OpeningCheck().isSafe(level.board, depth: 1),
          isTrue,
          reason: 'level $n has a fatal first move',
        );
      }
      expect(repo.bundledCount, 300);
    });

    test(
      'locks start at level 101 and stay on medium-or-harder levels',
      () async {
        var locked = 0;
        for (var n = 1; n <= 300; n++) {
          final board = (await repo.load(n)).board;
          if (!board.hasLocks) continue;
          locked++;
          expect(LockedBottles.wanted(n), isTrue, reason: 'level $n');
          final i = board.bottles.indexWhere((b) => b.lock != null);
          expect(board.isLocked(i), isTrue, reason: 'level $n opens at once');
          expect(
            board.bottles[i].layers,
            isNot(contains(board.bottles[i].lock)),
            reason: 'level $n locks its own key',
          );
        }
        expect((await repo.load(101)).board.hasLocks, isTrue);
        expect(locked, greaterThan(60));
      },
    );

    test(
      'small bottles start at level 151 and are empty at the start',
      () async {
        var small = 0;
        for (var n = 1; n <= 300; n++) {
          final board = (await repo.load(n)).board;
          final shrunk = board.bottles.where(
            (b) => b.capacity < defaultBottleCapacity,
          );
          if (shrunk.isEmpty) continue;
          small++;
          expect(SmallBottles.wanted(n), isTrue, reason: 'level $n');
          expect(board.hasLocks, isFalse, reason: 'level $n stacks mechanics');
          for (final b in shrunk) {
            expect(b.capacity, SmallBottles.capacity);
            expect(b.isEmpty, isTrue, reason: 'level $n');
          }
        }
        expect((await repo.load(151)).board.bottles.last.capacity, 3);
        expect(small, greaterThan(25));
      },
    );

    test('covered layers never force a guess', () async {
      // Levels whose default covering forced a guess before the level tool
      // stored another one; checking all 260 takes minutes.
      for (final n in [41, 55, 119, 200, 300]) {
        final board = (await repo.load(n)).board;
        expect(
          board.bottles.any((b) => b.hidden > 0),
          isTrue,
          reason: 'level $n covers nothing',
        );
        expect(
          const ForcedGuessCheck().isFair(board, seed: n),
          isTrue,
          reason: 'level $n',
        );
      }
    });

    test('is deterministic for a given level', () async {
      final a = await repo.load(42);
      final b = await PackLevelRepository(bundle: _FileBundle()).load(42);
      expect(a.board, b.board);
    });
  });
}
