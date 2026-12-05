// Soak test: plays levels back to back in the real app and logs frame
// times and memory after each one. A leak shows up as numbers that keep
// climbing level after level.
//
// Run on a device or emulator (not part of scripts/check.sh):
//   flutter test integration_test/soak_test.dart -d <device> \
//     --dart-define-from-file=config/dev.json
// Optional: --dart-define=SOAK_LEVELS=15
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/app/router/app_router.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/game_hud.dart';
import 'package:tint_tangle/main.dart' as app;

String _seen = '';

const _levels = int.fromEnvironment('SOAK_LEVELS', defaultValue: 10);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('plays levels back to back without slowing down', (tester) async {
    final frames = <FrameTiming>[];
    void onTimings(List<FrameTiming> t) => frames.addAll(t);
    SchedulerBinding.instance.addTimingsCallback(onTimings);

    // main() installs its own error handler; keep the test binding's so
    // any error fails the run with its real message.
    final onError = FlutterError.onError;
    await app.main();
    FlutterError.onError = onError;
    await _settle(tester, const Duration(seconds: 3));

    final report = <String>[];
    for (var n = 1; n <= _levels; n++) {
      appRouter.go('/play/$n');
      final bloc = await _waitForBloc(tester, n);
      frames.clear();

      final plan = const Solver().solve(bloc.state.board);
      expect(plan.moves, isNotEmpty, reason: 'level $n has a solution');
      for (final move in plan.moves) {
        // Taps are ignored while a pour animates: wait for the board to
        // take this move and its animation to end before the next one.
        final before = bloc.state.board;
        bloc
          ..add(BottleTapped(move.from))
          ..add(BottleTapped(move.to));
        await _until(
          tester,
          () => bloc.state.board != before && bloc.state.pendingMove == null,
        );
      }
      await _until(tester, () => bloc.state.isWon);
      // Let the win panel, stars and coin flights play out, as a player
      // would see them.
      await _settle(tester, const Duration(seconds: 4));

      report.add(_line(n, frames));
      // The device log is the report; reportData only reaches the driver.
      // ignore: avoid_print
      print(report.last);
    }

    SchedulerBinding.instance.removeTimingsCallback(onTimings);
    binding.reportData = {'soak': report};
  });
}

Future<LevelBloc> _waitForBloc(WidgetTester tester, int level) async {
  LevelBloc? bloc;
  await _until(tester, () {
    final hud = find.byType(GameHud);
    if (hud.evaluate().isEmpty) return false;
    final b = tester.element(hud.first).read<LevelBloc>();
    _seen = 'level ${b.state.levelNumber} closed ${b.isClosed} '
        'status ${b.state.status}';
    if (b.state.levelNumber != level || b.isClosed) return false;
    bloc = b;
    return true;
  }, timeout: const Duration(seconds: 20));
  // The board needs a moment to lay out before pours animate.
  await _settle(tester, const Duration(milliseconds: 800));
  return bloc!;
}

Future<void> _until(
  WidgetTester tester,
  bool Function() done, {
  Duration timeout = const Duration(seconds: 10),
}) async {
  final end = DateTime.now().add(timeout);
  while (!done()) {
    if (DateTime.now().isAfter(end)) {
      final route = appRouter.routerDelegate.currentConfiguration.uri;
      final huds = find.byType(GameHud).evaluate().length;
      fail('timed out waiting (route $route, game screens $huds, $_seen)');
    }
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _settle(WidgetTester tester, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

String _line(int level, List<FrameTiming> frames) {
  final total = [for (final f in frames) f.totalSpan.inMicroseconds / 1000]
    ..sort();
  double pct(double p) =>
      total.isEmpty ? 0 : total[((total.length - 1) * p).round()];
  final avg = total.isEmpty ? 0 : total.reduce((a, b) => a + b) / total.length;
  final jank = total.where((t) => t > 16.7).length;
  final rss = ProcessInfo.currentRss / (1024 * 1024);
  return 'SOAK level=$level frames=${total.length} '
      'avgMs=${avg.toStringAsFixed(1)} p90Ms=${pct(0.9).toStringAsFixed(1)} '
      'maxMs=${pct(1).toStringAsFixed(1)} jank=$jank '
      'rssMB=${rss.toStringAsFixed(0)}';
}
