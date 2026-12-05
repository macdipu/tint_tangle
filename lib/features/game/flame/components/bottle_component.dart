import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/game/flame/render/board_layout.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/lock_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/plug_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/stream_painter.dart';
import 'package:tint_tangle/features/game/flame/render/symbol_renderer.dart';

/// One glass bottle with liquid. Anchored at its mouth so tilting to pour
/// pivots around the lip.
class BottleComponent extends PositionComponent with TapCallbacks {
  BottleComponent({
    required this.index,
    required this.back,
    required this.front,
    required this.renderer,
    required this.onTap,
    required this.layers,
    this.symbols,
    this.locks,
    this.plug,
    this.jar = JarSpec.flask,
    this.cork = const WoodCork(),
  }) : super(
         size: Vector2(jar.width, jar.height),
         anchor: Anchor(0.5, jar.neckTop / jar.height),
       );

  /// Pixels (design space) a selected bottle rises.
  static const liftDesign = 44.0;

  final int index;
  final Sprite back;
  final Sprite front;
  final LiquidRenderer renderer;
  final void Function(int index) onTap;

  /// Shape of the glass; the art in [back] and [front] matches it.
  final JarSpec jar;

  /// Stopper drawn when [completed].
  final CorkStyle cork;

  /// Colour-blind symbols, drawn over the glass when [showSymbols] is on.
  final SymbolRenderer? symbols;

  /// Draws the cork plug of a small bottle.
  final PlugRenderer? plug;

  /// Holds one layer less (small-bottle mechanic). Set by the board.
  bool small = false;

  /// Draws the padlock while [lockColor] is set.
  final LockRenderer? locks;

  /// Key color while this bottle is locked, else null. Set by the board.
  Color? lockColor;

  /// The key color just opened, fading out over [_unlockTime].
  Color? _opened;
  double _unlockT = 0;
  static const _unlockTime = 0.35;

  /// Opens the lock with a short fade.
  void unlock() {
    if (lockColor == null) return;
    _opened = lockColor;
    lockColor = null;
    _unlockT = 0;
  }

  /// Set by the board from the colour-blind setting.
  bool showSymbols = false;

  /// Symbols drawn in the last frame (for tests).
  int symbolsDrawn = 0;

  /// Liquid runs bottom to top. Mutated in place while pouring.
  List<LiquidLayer> layers;

  /// Covered layers sit at the bottom, so the first run tells.
  bool get _hasCovered =>
      layers.isNotEmpty && layers.first.color == TintPalette.mystery;

  /// Hinted bottles pulse a soft glow.
  bool highlighted = false;

  /// Full of one color: shown corked with a soft glow.
  bool completed = false;

  /// Set by the board when this bottle is picked up.
  bool selected = false;

  Offset _rest = Offset.zero;
  double _scale = 1;
  double _lift = 0;
  double _time = 0;
  double _shake = 0;
  double _hopDelay = -1;
  double _hopT = -1;

  bool _posing = false;
  double _poseX = 0;
  double _poseY = 0;

  final Paint _spritePaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _glow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 26
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
  final Paint _hintRing = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7;
  static final Paint _doneGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 18
    ..color = const Color(0x40FFE9A3)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);

  /// Mouth position when resting on its pedestal.
  Offset get restMouth => _rest;
  double get restScale => _scale;

  /// Moves the bottle to a layout slot.
  void place(BottleSlot slot) {
    _rest = slot.mouth;
    _scale = slot.scale;
    scale.setAll(slot.scale);
    _applyPosition();
  }

  /// Takes control of position and angle (used by the pour animation).
  void pose(Offset mouth, double radians) {
    _posing = true;
    _poseX = mouth.dx;
    _poseY = mouth.dy;
    angle = radians;
  }

  void releasePose() {
    _posing = false;
    angle = 0;
    _applyPosition();
  }

  /// Plays the "no" shake.
  void shake() => _shake = 0.32;

  /// Little celebratory hop after [delay] seconds.
  void hop(double delay) {
    _hopDelay = delay;
    _hopT = -1;
  }

  /// Total liquid in layer units.
  double get totalAmount => layers.fold(0, (s, l) => s + l.amount);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    if (_opened != null) {
      _unlockT += dt;
      if (_unlockT >= _unlockTime) _opened = null;
    }
    final target = selected ? 1.0 : 0.0;
    _lift += (target - _lift) * (1 - math.exp(-dt * 16));
    if (_shake > 0) _shake = math.max(0, _shake - dt);

    if (_hopDelay >= 0) {
      _hopDelay -= dt;
      if (_hopDelay < 0) _hopT = 0;
    }
    if (_hopT >= 0) {
      _hopT += dt;
      if (_hopT > 0.5) _hopT = -1;
    }
    _applyPosition();
  }

  void _applyPosition() {
    if (_posing) {
      position.setValues(_poseX, _poseY);
      return;
    }
    final shakeX = _shake > 0
        ? math.sin(_shake * 70) * 9 * _scale * (_shake / 0.32)
        : 0.0;
    final hopY = _hopT >= 0 ? math.sin(math.pi * _hopT / 0.5) * 30 * _scale : 0;
    position.setValues(
      _rest.dx + shakeX,
      _rest.dy - _lift * liftDesign * _scale - hopY,
    );
  }

  @override
  void render(Canvas canvas) {
    // A white glow vanished against the purple lab, so hints pulse gold
    // behind the glass and get a crisp outline over it.
    final pulse = 0.5 + 0.5 * math.sin(_time * 6);
    if (highlighted) {
      _glow.color = Color.fromRGBO(255, 205, 70, 0.55 + 0.35 * pulse);
      canvas.drawPath(jar.glass, _glow);
    }
    if (completed) canvas.drawPath(jar.glass, _doneGlow);
    back.render(canvas, size: size, overridePaint: _spritePaint);
    renderer.paint(canvas, layers, counterRotation: -angle);
    if (small) plug?.paint(canvas);
    front.render(canvas, size: size, overridePaint: _spritePaint);
    final symbols = this.symbols;
    if (symbols != null && (showSymbols || _hasCovered)) {
      symbols.paint(
        canvas,
        layers,
        counterRotation: -angle,
        coveredOnly: !showSymbols,
      );
      symbolsDrawn = symbols.lastDrawn;
    } else {
      symbolsDrawn = 0;
    }
    final locks = this.locks;
    if (locks != null) {
      final key = lockColor;
      final opened = _opened;
      if (key != null) {
        locks.paint(canvas, key);
      } else if (opened != null) {
        locks.paint(canvas, opened, opacity: 1 - _unlockT / _unlockTime);
      }
    }
    if (highlighted) {
      _hintRing.color = Color.fromRGBO(255, 222, 120, 0.6 + 0.4 * pulse);
      canvas.drawPath(jar.glass, _hintRing);
    }
    if (completed) cork.paint(canvas, jar);
  }

  @override
  void onTapDown(TapDownEvent event) => onTap(index);
}

/// Brass pedestal under a bottle. Static: it stays put while the bottle lifts.
class PedestalComponent extends PositionComponent {
  PedestalComponent({required this.sprite})
    : super(size: Vector2(300, 140), anchor: const Anchor(150 / 300, 46 / 140));

  final Sprite sprite;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Pedestal anchor sits at the bottle base center, 554 design units
  /// below the mouth (see pedestalBottleAnchor in the asset tool).
  static const baseOffset = 554.0;

  void place(BottleSlot slot) {
    scale.setAll(slot.scale);
    position.setValues(slot.mouth.dx, slot.mouth.dy + baseOffset * slot.scale);
  }

  @override
  void render(Canvas canvas) {
    sprite.render(canvas, size: size, overridePaint: _paint);
  }
}

/// The falling liquid between a pouring bottle and its target.
class StreamComponent extends Component {
  StreamComponent({this.reduceMotion = _never, this.style = PourStyle.standard})
    : super(priority: 40);

  static bool _never() => false;

  /// Read every frame; no splash when motion is reduced.
  final bool Function() reduceMotion;

  /// Equipped stream finish.
  final PourStyle style;

  double fromX = 0;
  double fromY = 0;
  double toY = 0;
  double width = 8;
  double opacity = 0;
  Color color = const Color(0xFFFFFFFF);

  /// Droplets drawn in the last frame (for tests).
  int dropsDrawn = 0;

  double _time = 0;
  late final StreamPainter _painter = StreamPainter(style);

  @override
  void update(double dt) {
    super.update(dt);
    if (opacity > 0.01) _time += dt;
  }

  @override
  void render(Canvas canvas) {
    dropsDrawn = _painter.paint(
      canvas,
      x: fromX,
      fromY: fromY,
      toY: toY,
      width: width,
      color: color,
      opacity: opacity,
      time: _time,
      splash: !reduceMotion(),
    );
  }
}
