import 'package:flutter/widgets.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_renderer.dart';
import 'package:tint_tangle/features/game/flame/render/stream_painter.dart';

/// A small board drawn with [look] by the game's own renderers, so what the
/// player tries on is what they get: the backdrop, three bottles on their
/// shelves (one corked, one being poured into).
///
/// [single] shows one bottle instead, for Store cards: corked, or being
/// poured into when [pouring] (pour items).
class LookPreview extends StatefulWidget {
  const LookPreview({
    required this.look,
    this.height = 200,
    this.single = false,
    this.pouring = true,
    this.showBackground = true,
    super.key,
  });

  final Look look;
  final double height;
  final bool single;
  final bool pouring;
  final bool showBackground;

  @override
  State<LookPreview> createState() => _LookPreviewState();
}

class _LookPreviewState extends State<LookPreview> {
  late LiquidRenderer _renderer = _makeRenderer();
  late StreamPainter _stream = StreamPainter(widget.look.pour);

  LiquidRenderer _makeRenderer() =>
      widget.look.liquid.createRenderer(widget.look.jar);

  @override
  void didUpdateWidget(LookPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.look;
    if (old.jar != widget.look.jar || old.liquid.id != widget.look.liquid.id) {
      _renderer = _makeRenderer();
    }
    if (old.pour != widget.look.pour) _stream = StreamPainter(widget.look.pour);
  }

  static List<LiquidLayer> _layers(List<int> colors) => [
    for (final c in colors) LiquidLayer(TintPalette.liquid[c], 1),
  ];

  static final List<_Spec> _board = [
    _Spec(_layers([0, 1, 0, 2])),
    _Spec(_layers([3, 3, 3, 3]), corked: true),
    _Spec(_layers([1, 2]), stream: true),
  ];
  static final _corked = _Spec(_layers([3, 3, 3, 3]), corked: true);
  static final _poured = _Spec(_layers([4, 4]), stream: true);

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final specs = widget.single
        ? <_Spec>[if (widget.pouring) _poured else _corked]
        : [
            for (final s in _board)
              if (s.stream && !widget.pouring) _Spec(s.layers) else s,
          ];
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.showBackground)
                Image.asset(
                  'assets/images/${look.backgroundKey}',
                  fit: BoxFit.cover,
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final spec in specs)
                      Flexible(
                        child: FittedBox(
                          child: _Bottle(
                            look: look,
                            renderer: _renderer,
                            stream: _stream,
                            spec: spec,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Spec {
  const _Spec(this.layers, {this.corked = false, this.stream = false});

  final List<LiquidLayer> layers;
  final bool corked;
  final bool stream;
}

/// One bottle on its shelf, laid out in the art's design space (the same
/// numbers the game uses: shelf anchor 554 below the mouth), with room
/// above it for a falling stream.
class _Bottle extends StatelessWidget {
  const _Bottle({
    required this.look,
    required this.renderer,
    required this.stream,
    required this.spec,
  });

  final Look look;
  final LiquidRenderer renderer;
  final StreamPainter stream;
  final _Spec spec;

  static const _shelfSize = Size(300, 140);
  static const _shelfAnchor = Offset(150, 46);
  static const _shelfBelowMouth = 554.0;
  static const _headroom = 150.0;

  @override
  Widget build(BuildContext context) {
    final jar = look.jar;
    final shelfTop =
        _headroom + jar.neckTop + _shelfBelowMouth - _shelfAnchor.dy;
    final bottleLeft = _shelfAnchor.dx - jar.width / 2;
    return SizedBox(
      width: _shelfSize.width,
      height: shelfTop + _shelfSize.height,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: shelfTop,
            width: _shelfSize.width,
            height: _shelfSize.height,
            child: Image.asset('assets/images/${look.shelf.imageKey}'),
          ),
          Positioned(
            left: bottleLeft,
            top: _headroom,
            width: jar.width,
            height: jar.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/images/${jar.backKey}'),
                CustomPaint(
                  painter: _LiquidPainter(renderer: renderer, spec: spec),
                ),
                Image.asset('assets/images/${jar.frontKey}'),
                if (spec.corked) CustomPaint(painter: _CorkPainter(look)),
              ],
            ),
          ),
          if (spec.stream)
            Positioned(
              left: bottleLeft,
              top: 0,
              width: jar.width,
              height: _headroom + jar.height,
              child: CustomPaint(
                painter: _StreamPainter(
                  stream: stream,
                  jar: jar,
                  spec: spec,
                  headroom: _headroom,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter({required this.renderer, required this.spec});

  final LiquidRenderer renderer;
  final _Spec spec;

  @override
  void paint(Canvas canvas, Size size) => renderer.paint(canvas, spec.layers);

  @override
  bool shouldRepaint(_LiquidPainter old) =>
      old.renderer != renderer || old.spec != spec;
}

class _CorkPainter extends CustomPainter {
  _CorkPainter(this.look);

  final Look look;

  @override
  void paint(Canvas canvas, Size size) => look.cork.paint(canvas, look.jar);

  @override
  bool shouldRepaint(_CorkPainter old) => old.look != look;
}

/// A still frame of the pour: the stream lands on the top surface.
class _StreamPainter extends CustomPainter {
  _StreamPainter({
    required this.stream,
    required this.jar,
    required this.spec,
    required this.headroom,
  });

  final StreamPainter stream;
  final JarSpec jar;
  final _Spec spec;
  final double headroom;

  @override
  void paint(Canvas canvas, Size size) {
    final units = spec.layers.fold<double>(0, (s, l) => s + l.amount);
    stream.paint(
      canvas,
      x: jar.columnCenterX,
      fromY: 0,
      toY: headroom + jar.liquidBottom - units * jar.layerHeight,
      width: 16,
      color: spec.layers.last.color,
      opacity: 1,
      time: 0.2,
    );
  }

  @override
  bool shouldRepaint(_StreamPainter old) =>
      old.stream != stream || old.jar != jar || old.spec != spec;
}
