import 'package:test/test.dart';
import 'package:tint_engine/tint_engine.dart';

void main() {
  const check = OpeningCheck();
  const generator = LevelGenerator(maxAttempts: 200000);

  group('OpeningCheck', () {
    test('tutorial levels cannot be lost', () {
      for (var n = 1; n <= TutorialLevels.count; n++) {
        final board = TutorialLevels.board(n)!;
        final report = check.inspect(board);
        expect(report.firstTrapDepth, isNull, reason: 'level $n');
        expect(report.trapShare, 0);
        expect(check.isSafe(board), isTrue);
      }
    });

    test('finds fatal first moves in one-empty-bottle layouts', () {
      var fatal = 0;
      for (var seed = 1; seed <= 4; seed++) {
        final state = generator
            .generate(const LevelParams(colors: 7, emptyBottles: 1), seed)
            .state;
        final report = check.inspect(state);
        expect(report.trapShare, inInclusiveRange(0, 1));
        expect(check.isSafe(state, depth: 1), report.safeTo(1));
        if (report.firstTrapDepth == 1) fatal++;
      }
      expect(fatal, greaterThan(0));
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('trap positions are really lost', () {
      final state = generator
          .generate(const LevelParams(colors: 7, emptyBottles: 1), 1)
          .state;
      const solver = Solver(maxNodes: 200000);
      for (final move in PourRules.legalMoves(state, prunePointless: true)) {
        final child = PourRules.pour(state, move.from, move.to)!.state;
        final lost = !check.solver.solve(child).isSolved;
        if (lost) {
          expect(
            solver.solve(child).isSolved,
            isFalse,
            reason: 'a bigger search must not find a win either',
          );
        }
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('report counts and depth', () {
      const report = OpeningReport(checked: [4, 10, 20], traps: [0, 2, 3]);
      expect(report.firstTrapDepth, 2);
      expect(report.safeTo(1), isTrue);
      expect(report.safeTo(2), isFalse);
      expect(report.trapShare, closeTo(5 / 34, 1e-9));
    });
  });

  group('TutorialLevels', () {
    test('level 1 is one pour, level 2 is two', () {
      const solver = Solver(weight: 1);
      expect(solver.solve(TutorialLevels.board(1)!).solutionLength, 1);
      expect(solver.solve(TutorialLevels.board(2)!).solutionLength, 2);
      expect(
        PourRules.legalMoves(TutorialLevels.board(2)!, prunePointless: true),
        hasLength(1),
      );
    });

    test('generated levels have no board', () {
      expect(TutorialLevels.board(3), isNull);
    });
  });

  group('LevelAnalyzer par', () {
    test('par is never above the found solution and exact when cheap', () {
      const analyzer = LevelAnalyzer();
      const optimal = Solver(weight: 1, maxNodes: 300000);
      for (var seed = 1; seed <= 4; seed++) {
        final state = generator
            .generate(const LevelParams(colors: 4), seed)
            .state;
        final a = analyzer.analyze(state, seed: seed);
        expect(a.par, lessThanOrEqualTo(a.solutionLength));
        expect(a.par, optimal.solve(state).solutionLength);
      }
    });
  });
}
