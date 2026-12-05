import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/flame/components/bottle_component.dart';
import 'package:tint_tangle/features/game/flame/components/hint_arrow_component.dart';
import 'package:tint_tangle/features/game/flame/components/tutorial_hand_component.dart';
import 'package:tint_tangle/features/game/flame/effects/pour_timeline.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/game/flame/render/board_layout.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/lock_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/plug_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/symbol_renderer.dart';
import 'package:tint_tangle/features/game/flame/tint_tangle_game.dart';
import 'package:tint_tangle/services/audio/audio_service.dart';

/// Lays out the bottles, forwards taps to the bloc and animates the result.
///
/// The bloc decides everything; this component only draws. A pour is
/// animated for [PourTimeline.total] seconds, then the visuals snap to the
/// bloc board and [PourAnimationFinished] is sent.
class BoardComponent extends PositionComponent
    with
        HasGameReference<TintTangleGame>,
        FlameBlocListenable<LevelBloc, LevelPlayState> {
  BoardComponent({required this.audio});

  final AudioService audio;

  /// Fraction of the screen kept free for the HUD (top, bottom) until the
  /// real overlay edges are known.
  static const topInset = 0.15;
  static const bottomInset = 0.13;

  Look get _look => game.look;
  late final LiquidRenderer _renderer = _look.liquid.createRenderer(_look.jar);
  late final SymbolRenderer _symbols = SymbolRenderer(_look.jar);
  late final LockRenderer _locks = LockRenderer(_look.jar);
  late final PlugRenderer _plug = PlugRenderer(_look.jar);
  final List<BottleComponent> _bottles = [];
  final List<PedestalComponent> _pedestals = [];
  late final StreamComponent _stream = StreamComponent(
    reduceMotion: () => game.reduceMotion,
    style: _look.pour,
  );

  int _lastInvalidTick = 0;
  int? _lastSelected;
  LevelStatus _lastStatus = LevelStatus.idle;

  /// Finished bottles last time, so a new one buzzes once; null until the
  /// first state, so a resumed level does not buzz for old ones.
  int? _lastDone;

  // Active pour.
  Move? _move;
  double _t = 0;
  BottleComponent? _src;
  BottleComponent? _dst;
  LiquidLayer? _srcTop;
  LiquidLayer? _dstTop;
  double _srcStart = 0;
  double _dstStart = 0;
  Offset _startPos = Offset.zero;
  double _side = 1;

  @override
  Future<void> onLoad() async {
    await add(_stream);
    await add(
      HintArrowComponent(
        bottleAt: bottleAt,
        reduceMotion: () => game.reduceMotion,
        ceiling: () => game.hudBottom,
      ),
    );
    if (game.showsTutorialHand) {
      await add(
        TutorialHandComponent(
          bottleAt: bottleAt,
          reduceMotion: () => game.reduceMotion,
        ),
      );
    }
  }

  /// Bottle [index], or null when out of range.
  BottleComponent? bottleAt(int index) =>
      index >= 0 && index < _bottles.length ? _bottles[index] : null;

  /// The bottles in board order (read-only view, for tests).
  List<BottleComponent> get bottles => List.unmodifiable(_bottles);

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    relayout();
  }

  @override
  void onInitialState(LevelPlayState state) => _rebuild(state);

  @override
  void onNewState(LevelPlayState state) {
    if (_move != null) return; // Pour in flight; snap when it ends.
    if (state.status == LevelStatus.animating && state.pendingMove != null) {
      _startPour(state);
      return;
    }
    _sync(state);
  }

  List<LiquidLayer> _layersOf(Bottle b) => LiquidLayer.fromColors([
    for (var i = 0; i < b.length; i++)
      if (b.isHidden(i))
        TintPalette.mystery
      else
        TintPalette.liquid[b.layers[i] % TintPalette.liquid.length],
  ]);

  void _rebuild(LevelPlayState state) {
    _bottles
      ..forEach((b) => b.removeFromParent())
      ..clear();
    _pedestals
      ..forEach((p) => p.removeFromParent())
      ..clear();

    final look = _look;
    final back = Sprite(game.images.fromCache(look.jar.backKey));
    final front = Sprite(game.images.fromCache(look.jar.frontKey));
    final pedestal = Sprite(game.images.fromCache(look.shelf.imageKey));

    for (var i = 0; i < state.board.bottleCount; i++) {
      final ped = PedestalComponent(sprite: pedestal)..priority = -10;
      final bottle = BottleComponent(
        index: i,
        back: back,
        front: front,
        renderer: _renderer,
        symbols: _symbols,
        locks: _locks,
        plug: _plug,
        jar: look.jar,
        cork: look.cork,
        onTap: (index) => bloc.add(BottleTapped(index)),
        layers: _layersOf(state.board.bottles[i]),
      );
      _pedestals.add(ped);
      _bottles.add(bottle);
      unawaited(addAll([ped, bottle]));
    }
    _layout();
    _sync(state);
  }

  /// Gap kept between the board and the HUD / helper bar.
  static const overlayGap = 6.0;

  /// Lays the bottles out again (screen or overlay size changed).
  void relayout() {
    if (isMounted && _bottles.isNotEmpty) _layout();
  }

  void _layout() {
    final w = game.size.x;
    final h = game.size.y;
    var top = (game.hudBottom ?? h * topInset) + overlayGap;
    var bottom = (game.barTop ?? h * (1 - bottomInset)) - overlayGap;
    // Overlays that leave almost no room (tiny window): use the fractions.
    if (bottom - top < h * 0.4) {
      top = h * topInset;
      bottom = h * (1 - bottomInset);
    }
    final area = Rect.fromLTRB(8, top, w - 8, bottom);
    final slots = BoardLayout.compute(area: area, count: _bottles.length);
    for (var i = 0; i < _bottles.length; i++) {
      _bottles[i].place(slots[i]);
      _pedestals[i].place(slots[i]);
    }
  }

  /// Shows the padlock while bottle [i] is locked; a lock that just
  /// opened fades out. An undo that locks it again shows it straight away.
  void _syncLock(BottleComponent b, LevelState board, int i) {
    final key = board.bottles[i].lock;
    if (key != null && board.isLocked(i)) {
      b.lockColor = TintPalette.liquid[key % TintPalette.liquid.length];
    } else if (b.lockColor != null) {
      b.unlock();
    }
  }

  void _sync(LevelPlayState state) {
    if (state.board.bottleCount != _bottles.length) {
      _rebuild(state);
      return;
    }
    final hint = state.hint;
    var done = 0;
    for (var i = 0; i < _bottles.length; i++) {
      _syncLock(_bottles[i], state.board, i);
      _bottles[i].small =
          state.board.bottles[i].capacity < defaultBottleCapacity;
    }
    for (var i = 0; i < _bottles.length; i++) {
      _bottles[i]
        ..layers = _layersOf(state.board.bottles[i])
        ..completed = state.board.bottles[i].isComplete
        ..selected = state.selected == i
        ..highlighted = hint != null && (hint.from == i || hint.to == i)
        ..priority = 0;
    }
    for (final b in _bottles) {
      if (b.completed) done++;
    }
    // The win has its own, stronger buzz.
    if (_lastDone != null && done > _lastDone! && !state.isWon) {
      game.haptics.bottleDone();
    }
    _lastDone = done;

    if (state.selected != _lastSelected) {
      audio.play(state.selected != null ? Sfx.select : Sfx.deselect);
      if (state.selected != null) game.haptics.select();
    }
    _lastSelected = state.selected;

    if (state.invalidTick != _lastInvalidTick) {
      _lastInvalidTick = state.invalidTick;
      final i = state.invalidIndex;
      if (i != null && i < _bottles.length) _bottles[i].shake();
      audio.play(Sfx.invalid);
      game.haptics.invalid();
    }

    if (state.status == LevelStatus.won && _lastStatus != LevelStatus.won) {
      audio.play(Sfx.win);
      game.haptics.win();
      var n = 0;
      for (final b in _bottles) {
        if (b.layers.isNotEmpty) b.hop(0.08 * n++);
      }
    }
    _lastStatus = state.status;
  }

  void _startPour(LevelPlayState state) {
    final move = state.pendingMove!;
    final src = _bottles[move.from];
    final dst = _bottles[move.to];

    // Visuals still show the pre-move layers; the bloc board is post-move.
    _srcTop = src.layers.isEmpty ? null : src.layers.last;
    final color = TintPalette.liquid[move.color % TintPalette.liquid.length];
    if (dst.layers.isNotEmpty && dst.layers.last.color == color) {
      _dstTop = dst.layers.last;
    } else {
      _dstTop = LiquidLayer(color, 0);
      dst.layers.add(_dstTop!);
    }
    _srcStart = _srcTop?.amount ?? 0;
    _dstStart = _dstTop!.amount;

    src.selected = false;
    _startPos = Offset(src.position.x, src.position.y);
    _side = dst.restMouth.dx >= src.restMouth.dx ? 1 : -1;
    _move = move;
    _src = src;
    _dst = dst;
    _t = 0;
    src.priority = 20;
    _stream.color = color;
    audio.play(Sfx.pour);
    game.haptics.pour();
  }

  @override
  void update(double dt) {
    super.update(dt);
    // Read every frame so toggling the setting applies live.
    final symbolsOn = game.colourBlind;
    for (var i = 0; i < _bottles.length; i++) {
      _bottles[i].showSymbols = symbolsOn;
    }
    final move = _move;
    if (move == null) return;
    _t += dt;
    final tl = PourTimeline(_t);
    final src = _src!;
    final dst = _dst!;
    final s = src.restScale;
    final theta = PourTimeline.maxTilt * tl.pose;

    // Neck half-width in design units: the lip is the pivot for the tilt.
    final jar = _look.jar;
    final lipHalf = jar.lipHalf;
    final lipDx = _side * lipHalf * math.cos(PourTimeline.maxTilt) * s;
    final lipDy = lipHalf * math.sin(PourTimeline.maxTilt) * s;
    final target = dst.restMouth;
    final poseX = target.dx - lipDx;
    final poseY = target.dy - 40 * s - lipDy;
    final p = tl.pose;
    src.pose(
      Offset(
        _startPos.dx + (poseX - _startPos.dx) * p,
        _startPos.dy + (poseY - _startPos.dy) * p,
      ),
      _side * theta,
    );

    final moved = tl.flow * move.count;
    _srcTop?.amount = math.max(0, _srcStart - moved);
    _dstTop!.amount = _dstStart + moved;

    final lipX = src.position.x + _side * lipHalf * math.cos(theta) * s;
    final lipY = src.position.y + lipHalf * math.sin(theta) * s;
    final surfaceY =
        target.dy +
        (jar.liquidBottom - dst.totalAmount * jar.layerHeight - jar.neckTop) *
            dst.restScale;
    _stream
      ..fromX = lipX
      ..fromY = lipY
      ..toY = surfaceY
      ..width = 6 * s + 3
      ..opacity = tl.streamOpacity;

    if (tl.isDone) _finishPour();
  }

  void _finishPour() {
    _stream.opacity = 0;
    _src?.releasePose();
    _move = null;
    _src = null;
    _dst = null;
    _srcTop = null;
    _dstTop = null;
    bloc.add(const PourAnimationFinished());
    _sync(bloc.state);
  }
}
