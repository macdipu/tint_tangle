import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/components/board_component.dart';
import 'package:tint_tangle/features/game/flame/components/bottle_component.dart';
import 'package:tint_tangle/features/game/flame/components/hint_arrow_component.dart';
import 'package:tint_tangle/features/game/flame/components/tutorial_hand_component.dart';
import 'package:tint_tangle/features/game/flame/effects/pour_timeline.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/game/flame/render/board_layout.dart';
import 'package:tint_tangle/features/game/flame/tint_tangle_game.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';

LevelBloc _tutorialBloc(int level) => LevelBloc(
  level: LevelData(
    number: level,
    board: TutorialLevels.board(level)!,
    par: level,
  ),
);

TintTangleGame _game(
  LevelBloc bloc, {
  SettingsCubit? settings,
  bool tutorialHand = true,
  Look look = Look.standard,
}) => TintTangleGame(
  bloc: bloc,
  audio: NoopAudioService(),
  settings: settings,
  tutorialHand: tutorialHand,
  look: look,
);

/// Lets bloc events run, then advances the game.
Future<void> _settle(TintTangleGame game, {double seconds = 0.1}) async {
  await Future<void>.delayed(Duration.zero);
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    game.update(1 / 60);
  }
  await Future<void>.delayed(Duration.zero);
  game.update(0);
}

Iterable<TutorialHandComponent> _hands(TintTangleGame game) =>
    game.descendants().whereType<TutorialHandComponent>();

Iterable<HintArrowComponent> _arrows(TintTangleGame game) =>
    game.descendants().whereType<HintArrowComponent>();

BoardComponent _board(TintTangleGame game) =>
    game.descendants().whereType<BoardComponent>().single;

void _render(TintTangleGame game) {
  final recorder = PictureRecorder();
  game.render(Canvas(recorder));
  recorder.endRecording().dispose();
}

/// Plays [move] through taps and lets the pour animation finish.
Future<void> _play(TintTangleGame game, Move move) async {
  game.bloc
    ..add(BottleTapped(move.from))
    ..add(BottleTapped(move.to));
  await _settle(game);
  await _settle(game, seconds: PourTimeline.total + 0.2);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWithGame<TintTangleGame>(
    'a locked bottle shows its padlock until the key color is done',
    () => _game(
      LevelBloc(
        level: LevelData(
          number: 101,
          board: LevelState.fromLayers(
            const [
              [1, 1, 1, 2],
              [2, 2, 2, 1],
              [3, 3, 3, 3],
              [],
            ],
            locks: const {2: 1},
          ),
          par: 3,
        ),
      ),
      tutorialHand: false,
    ),
    (game) async {
      await _settle(game);
      BottleComponent bottle(int i) => game
          .descendants()
          .whereType<BottleComponent>()
          .firstWhere((b) => b.index == i);
      expect(bottle(2).lockColor, isNotNull);
      expect(bottle(0).lockColor, isNull);
      expect(bottle(3).small, isFalse);
      _render(game);
      await _play(game, const Move(from: 0, to: 3, count: 1, color: 2));
      await _play(game, const Move(from: 1, to: 0, count: 1, color: 1));
      expect(game.bloc.state.board.isLocked(2), isFalse);
      expect(bottle(2).lockColor, isNull);
      _render(game);
    },
  );

  testWithGame<TintTangleGame>(
    'L1: hand shows the pour and is removed on win',
    () => _game(_tutorialBloc(1)),
    (game) async {
      await _settle(game, seconds: 1);
      final hand = _hands(game).single;
      final move = hand.move!;
      expect(hand.opacity, greaterThan(0));
      _render(game);

      await _play(game, move);
      expect(game.bloc.state.status, LevelStatus.won);
      expect(_hands(game), isEmpty);
    },
  );

  testWithGame<TintTangleGame>(
    'L2: hand hides during a pour and moves to the next move',
    () => _game(_tutorialBloc(2)),
    (game) async {
      await _settle(game, seconds: 1);
      final hand = _hands(game).single;
      final first = hand.move!;

      game.bloc
        ..add(BottleTapped(first.from))
        ..add(BottleTapped(first.to));
      await _settle(game, seconds: 0.4);
      expect(game.bloc.state.status, LevelStatus.animating);
      expect(hand.opacity, lessThan(0.05));

      await _settle(game, seconds: PourTimeline.total);
      expect(game.bloc.state.status, LevelStatus.idle);
      final second = hand.move!;
      expect(second, isNot(first));
      await _settle(game, seconds: 1);
      expect(hand.opacity, greaterThan(0));

      await _play(game, second);
      expect(game.bloc.state.status, LevelStatus.won);
      expect(_hands(game), isEmpty);
    },
  );

  testWithGame<TintTangleGame>(
    'picking up the source moves the hand to the target only',
    () => _game(_tutorialBloc(2)),
    (game) async {
      await _settle(game, seconds: 1);
      final hand = _hands(game).single;
      final move = hand.move!;
      game.bloc.add(BottleTapped(move.from));
      await _settle(game, seconds: 0.6);
      final target = _board(game).bottleAt(move.to)!;
      expect(hand.position.x, closeTo(target.position.x, 0.5));
    },
  );

  testWithGame<TintTangleGame>(
    'L1: picking up the other bottle still guides to its target',
    () => _game(_tutorialBloc(1)),
    (game) async {
      await _settle(game, seconds: 1);
      final hand = _hands(game).single;
      final hint = hand.move!;
      // Level 1 is won by pouring either way.
      game.bloc.add(BottleTapped(hint.to));
      await _settle(game, seconds: 0.6);
      expect(hand.move!.from, hint.to);
      expect(hand.move!.to, hint.from);
      expect(hand.opacity, greaterThan(0));
      final target = _board(game).bottleAt(hint.from)!;
      expect(hand.position.x, closeTo(target.position.x, 0.5));
    },
  );

  testWithGame<TintTangleGame>(
    'hint arrow points from source to target and fades on pick-up',
    () => _game(
      LevelBloc(
        level: LevelData(number: 2, board: TutorialLevels.board(2)!, par: 2),
        findHint: (board) async => const Solver().hint(board),
      ),
      tutorialHand: false,
    ),
    (game) async {
      await _settle(game);
      final arrow = _arrows(game).single;
      expect(arrow.opacity, 0);

      game.bloc.add(const HintPressed(free: true));
      await _settle(game, seconds: 0.5);
      final hint = game.bloc.state.hint!;
      expect(arrow.move, hint);
      expect(arrow.opacity, greaterThan(0.9));
      _render(game);

      game.bloc.add(BottleTapped(hint.from));
      await _settle(game, seconds: 0.5);
      expect(arrow.opacity, lessThan(0.05));
    },
  );

  testWithGame<TintTangleGame>(
    'the stream splashes droplets mid-pour',
    () => _game(_tutorialBloc(1), tutorialHand: false),
    (game) async {
      await _settle(game);
      final stream = game.descendants().whereType<StreamComponent>().single;
      final move = const Solver().hint(game.bloc.state.board)!;
      game.bloc
        ..add(BottleTapped(move.from))
        ..add(BottleTapped(move.to));
      await _settle(
        game,
        seconds: PourTimeline.approachDuration + PourTimeline.flowDuration / 2,
      );
      _render(game);
      expect(stream.opacity, greaterThan(0.5));
      expect(stream.dropsDrawn, greaterThan(0));
    },
  );

  testWithGame<TintTangleGame>(
    'a full non-default look loads, draws and pours',
    () => _game(
      _tutorialBloc(1),
      tutorialHand: false,
      look: const LookResolver().resolve(const {
        'jar': 'jar.apothecary',
        'liquid': 'liquid.velvet',
        'cork': 'cork.wax',
        'pour': 'pour.silk',
        'shelf': 'shelf.stone',
        'background': 'bg.library',
      }),
    ),
    (game) async {
      await _settle(game);
      final bottles = _board(game).bottles;
      expect(bottles.first.jar, JarSpec.apothecary);
      expect(bottles.first.cork, isA<WaxSeal>());
      final stream = game.descendants().whereType<StreamComponent>().single;
      expect(stream.style, PourStyle.silk);
      final move = const Solver().hint(game.bloc.state.board)!;
      game.bloc
        ..add(BottleTapped(move.from))
        ..add(BottleTapped(move.to));
      await _settle(
        game,
        seconds: PourTimeline.approachDuration + PourTimeline.flowDuration / 2,
      );
      _render(game);
      expect(stream.opacity, greaterThan(0.5));
      // Silk has no splash.
      expect(stream.dropsDrawn, 0);
      await _settle(game, seconds: PourTimeline.total);
      _render(game);
      expect(game.bloc.state.status, isNot(LevelStatus.animating));
    },
  );

  testWithGame<TintTangleGame>(
    'no hand on generated levels or when not allowed',
    () => _game(_tutorialBloc(1), tutorialHand: false),
    (game) async {
      await _settle(game);
      expect(_hands(game), isEmpty);
    },
  );

  testWithGame<TintTangleGame>(
    'colour-blind toggle adds and removes symbols live',
    () => _game(
      _tutorialBloc(2),
      settings: SettingsCubit(FakeSettingsRepository()),
      tutorialHand: false,
    ),
    (game) async {
      final settings = game.settings!;
      int drawn() =>
          _board(game).bottles.fold(0, (sum, b) => sum + b.symbolsDrawn);

      await _settle(game);
      _render(game);
      expect(drawn(), 0);

      await settings.setColourBlind(on: true);
      await _settle(game);
      _render(game);
      // L2: [0,0,0,1], [1,1,1], [0] -> one symbol per layer.
      expect(drawn(), 8);

      // Symbols ride along while a pour is in flight.
      game.bloc
        ..add(const BottleTapped(0))
        ..add(const BottleTapped(1));
      await _settle(game, seconds: PourTimeline.approachDuration + 0.2);
      _render(game);
      expect(drawn(), greaterThan(0));

      await settings.setColourBlind(on: false);
      await _settle(game);
      _render(game);
      expect(drawn(), 0);
    },
  );

  testWithGame<TintTangleGame>(
    'the board stays between the measured HUD and helper bar',
    () => _game(
      LevelBloc(
        level: LevelData(
          number: 11,
          board: LevelState.fromLayers(const [
            [1, 2, 3, 1],
            [2, 3, 1, 2],
            [3, 1, 2, 3],
            [],
            [],
            [],
          ]),
          par: 9,
        ),
      ),
    ),
    (game) async {
      // A small phone: 360 x 640 with a tall HUD and helper bar.
      game.onGameResize(Vector2(360, 640));
      const hudBottom = 130.0;
      const barTop = 520.0;
      game.setOverlayEdges(hudBottom: hudBottom, barTop: barTop);
      await _settle(game);

      final bottles = _board(game).bottles;
      expect(bottles, hasLength(6));
      for (final b in bottles) {
        final top = b.restMouth.dy - BoardLayout.mouthInset * b.restScale;
        final bottom = top + BoardLayout.contentHeight * b.restScale;
        expect(top, greaterThanOrEqualTo(hudBottom));
        expect(bottom, lessThanOrEqualTo(barTop));
      }
    },
  );
}
