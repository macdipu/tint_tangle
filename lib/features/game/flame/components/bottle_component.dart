import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:tint_tangle/features/game/flame/render/board_layout.dart';
import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/symbol_renderer.dart';

typedef _G = BottleGeometry;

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
  }) : super(
         size: Vector2(_G.designSize.width, _G.designSize.height),
         anchor: const Anchor(0.5, _G.neckTop / 640),
       );

  /// Pixels (design space) a selected bottle rises.
  static const liftDesign = 44.0;

  final int index;
  final Sprite back;
  final Sprite front;
  final LiquidRenderer renderer;
  final void Function(int index) onTap;

  /// Colour-blind symbols, drawn over the glass when [showSymbols] is on.
  final SymbolRenderer? symbols;

  /// Set by the board from the colour-blind setting.
  bool showSymbols = false;

  /// Symbols drawn in the last frame (for tests).
  int symbolsDrawn = 0;

  /// Liquid runs bottom to top. Mutated in place while pouring.
  List<LiquidLayer> layers;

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
  static final Path _glass = BottleGeometry.glassPath();
  static final _corkRect = RRect.fromLTRBR(
    80,
    20,
    176,
    62,
    const Radius.circular(12),
  );
  static final Paint _cork = Paint()
    ..shader = Gradient.linear(
      const Offset(0, 20),
      const Offset(0, 62),
      const [Color(0xFFE3B779), Color(0xFFB4824A), Color(0xFF8A5E32)],
      const [0, 0.5, 1],
    );
  static final Paint _corkShine = Paint()..color = const Color(0x40FFFFFF);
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
      canvas.drawPath(_glass, _glow);
    }
    if (completed) canvas.drawPath(_glass, _doneGlow);
    back.render(canvas, size: size, overridePaint: _spritePaint);
    renderer.paint(canvas, layers, counterRotation: -angle);
    front.render(canvas, size: size, overridePaint: _spritePaint);
    final symbols = this.symbols;
    if (showSymbols && symbols != null) {
      symbols.paint(canvas, layers, counterRotation: -angle);
      symbolsDrawn = symbols.lastDrawn;
    } else {
      symbolsDrawn = 0;
    }
    if (highlighted) {
      _hintRing.color = Color.fromRGBO(255, 222, 120, 0.6 + 0.4 * pulse);
      canvas.drawPath(_glass, _hintRing);
    }
    if (completed) {
      canvas
        ..drawRRect(_corkRect, _cork)
        ..drawRRect(
          RRect.fromLTRBR(88, 26, 168, 34, const Radius.circular(4)),
          _corkShine,
        );
    }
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
  StreamComponent({this.reduceMotion = _never}) : super(priority: 40);

  static bool _never() => false;

  /// Read every frame; no splash when motion is reduced.
  final bool Function() reduceMotion;

  double fromX = 0;
  double fromY = 0;
  double toY = 0;
  double width = 8;
  double opacity = 0;
  Color color = const Color(0xFFFFFFFF);

  /// Droplets drawn in the last frame (for tests).
  int dropsDrawn = 0;

  /// Splash droplets: each leaves the landing point on its own arc and
  /// loops every [_dropPeriod] seconds, offset by its phase.
  static const _dropPeriod = 0.42;
  static const _dropDx = [-1.6, -0.9, 0.8, 1.5, -0.3, 0.4];
  static const _dropUp = [2.2, 3.0, 2.8, 2.0, 3.6, 3.3];
  static const _dropPhase = [0.0, 0.55, 0.2, 0.75, 0.4, 0.9];

  double _time = 0;

  final Paint _body = Paint()..strokeCap = StrokeCap.round;
  final Paint _shine = Paint()..strokeCap = StrokeCap.round;
  final Paint _drop = Paint();
  Color? _dropFor;
  Color _dropColor = const Color(0xFFFFFFFF);

  @override
  void update(double dt) {
    super.update(dt);
    if (opacity > 0.01) _time += dt;
  }

  @override
  void render(Canvas canvas) {
    dropsDrawn = 0;
    if (opacity <= 0.01 || toY <= fromY) return;
    _body
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = width;
    _shine
      ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.35 * opacity)
      ..strokeWidth = width * 0.3;
    canvas
      ..drawLine(Offset(fromX, fromY), Offset(fromX, toY), _body)
      ..drawLine(
        Offset(fromX - width * 0.18, fromY),
        Offset(fromX - width * 0.18, toY),
        _shine,
      );
    if (reduceMotion()) return;
    if (color != _dropFor) {
      _dropFor = color;
      // Lighter than the liquid, or drops vanish against the same colour.
      _dropColor = Color.lerp(color, const Color(0xFFFFFFFF), 0.45)!;
    }
    // Small droplets hop out where the stream hits the surface.
    for (var i = 0; i < _dropDx.length; i++) {
      final k = (_time / _dropPeriod + _dropPhase[i]) % 1.0;
      final x = fromX + _dropDx[i] * width * k * 4;
      final y = toY - _dropUp[i] * width * 9 * k * (1 - k);
      _drop.color = _dropColor.withValues(alpha: opacity * (1 - k));
      canvas.drawCircle(Offset(x, y), width * 0.7 * (1 - 0.4 * k), _drop);
      dropsDrawn++;
    }
  }
}
