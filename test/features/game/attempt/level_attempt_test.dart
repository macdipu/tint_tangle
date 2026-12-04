import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';

LevelData level({int number = 7}) => LevelData(
  number: number,
  board: LevelState.fromLayers(const [
    [1, 2, 1, 2],
    [2, 1, 2, 1],
    [],
  ]),
  par: 5,
);

/// Plays [pours] through a real bloc so the state is what the game makes.
Future<LevelPlayState> play(
  List<(int, int)> pours, {
  bool extraBottle = false,
  bool hint = false,
}) async {
  final bloc = LevelBloc(
    level: level(),
    findHint: (_) async => const Move(from: 0, to: 2, count: 1, color: 2),
  );
  if (extraBottle) {
    bloc.add(const ExtraBottlePressed(free: true));
    await pumpEventQueue();
  }
  if (hint) {
    bloc.add(const HintPressed(free: true));
    await pumpEventQueue();
  }
  for (final (from, to) in pours) {
    bloc
      ..add(BottleTapped(from))
      ..add(BottleTapped(to))
      ..add(const PourAnimationFinished());
    await pumpEventQueue();
  }
  final state = bloc.state;
  await bloc.close();
  return state;
}

void main() {
  const slot = 'level:7';

  test('slots: levels by number, the daily by day', () {
    expect(LevelAttempt.slotFor(level: 7), 'level:7');
    expect(
      LevelAttempt.slotFor(level: 0, challengeDay: 20261204),
      'daily:20261204',
    );
  });

  test('nothing to keep for a fresh level', () {
    expect(
      LevelAttempt.capture(LevelPlayState.start(level()), slot: slot),
      isNull,
    );
  });

  test('a used hint alone is kept (it counts against stars)', () async {
    final s = await play([], hint: true);
    expect(LevelAttempt.capture(s, slot: slot)?.hintsUsed, 1);
  });

  test('capture then restore gives back the same position', () async {
    final s = await play([(0, 2), (1, 0)]);
    expect(s.moves, 2);
    final attempt = LevelAttempt.capture(s, slot: slot)!;

    final back = attempt.restore(level())!;
    expect(back.board, s.board);
    expect(back.history, s.history);
    expect(back.undosLeft, s.undosLeft);
    expect(back.status, LevelStatus.idle);
  });

  test('pours into a bought bottle replay with that bottle', () async {
    // Bottle 3 is the extra one.
    final s = await play([(0, 3), (1, 2)], extraBottle: true);
    expect(s.board.bottleCount, 4);
    final back = LevelAttempt.capture(s, slot: slot)!.restore(level())!;
    expect(back.board, s.board);
    expect(back.extraBottlesUsed, 1);
  });

  test('survives a JSON round trip', () async {
    final s = await play([(0, 2)]);
    final attempt = LevelAttempt.capture(s, slot: slot)!;
    expect(LevelAttempt.fromJson(attempt.toJson()), attempt);
  });

  test('a save from another layout is not restored', () async {
    final attempt = LevelAttempt.capture(await play([(0, 2)]), slot: slot)!;
    final other = LevelData(
      number: 7,
      board: LevelState.fromLayers(const [
        [1, 1, 2, 2],
        [2, 2, 1, 1],
        [],
      ]),
      par: 4,
    );
    expect(attempt.restore(other), isNull);
  });

  test('a pour that does not replay throws the save away', () {
    final key = level().board.canonicalKey;
    LevelAttempt bad(List<({int from, int to})> pours, {int undos = 5}) =>
        LevelAttempt(
          slot: slot,
          initialKey: key,
          pours: pours,
          undosLeft: undos,
          extraBottlesUsed: 0,
          hintsUsed: 0,
          restarts: 0,
        );
    expect(bad([(from: 2, to: 0)]).restore(level()), isNull); // empty source
    expect(bad([(from: 0, to: 9)]).restore(level()), isNull); // no bottle 9
    expect(bad([(from: 0, to: 2)], undos: 99).restore(level()), isNull);
    expect(bad([(from: 0, to: 2)]).restore(level()), isNotNull);
  });

  test('junk JSON parses to null instead of throwing', () {
    expect(LevelAttempt.fromJson(null), isNull);
    expect(LevelAttempt.fromJson('x'), isNull);
    expect(LevelAttempt.fromJson({'v': 99}), isNull);
    expect(
      LevelAttempt.fromJson({
        'v': LevelAttempt.version,
        'slot': slot,
        'initial': 'k',
        'pours': [
          [0, 'x'],
        ],
        'undosLeft': 5,
        'extra': 0,
        'hints': 0,
        'restarts': 0,
      }),
      isNull,
    );
  });
}
