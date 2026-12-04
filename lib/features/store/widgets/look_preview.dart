import 'package:flutter/widgets.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/game/flame/look/look.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_layer.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_renderer.dart';

/// A small board drawn with [look]: the backdrop, three bottles on their
/// shelves (one corked), painted by the same renderers as the game, so
/// what the player tries on is what they get.
class LookPreview extends StatefulWidget {
  const LookPreview({required this.look, this.height = 200, super.key});

  final Look look;
  final double height;

  @override
  State<LookPreview> createState() => _LookPreviewState();
}

class _LookPreviewState extends State<LookPreview> {
  late LiquidRenderer _renderer = _make();

  LiquidRenderer _make() => widget.look.liquid.createRenderer(widget.look.jar);

  @override
  void didUpdateWidget(LookPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.look;
    if (old.jar != widget.look.jar || old.liquid.id != widget.look.liquid.id) {
      _renderer = _make();
    }
  }

  static List<LiquidLayer> _layers(List<int> colors) => [
    for (final c in colors) LiquidLayer(TintPalette.liquid[c], 1),
  ];

  static final List<(List<LiquidLayer>, bool)> _bottles = [
    (_layers([0, 1, 0, 2]), false),
    (_layers([3, 3, 3, 3]), true),
    (_layers([1, 2]), false),
  ];

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/${look.backgroundKey}',
                fit: BoxFit.cover,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final (layers, corked) in _bottles)
                      Flexible(
                        child: FittedBox(
                          child: _Bottle(
                            look: look,
                            renderer: _renderer,
                            layers: layers,
                            corked: corked,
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

/// One bottle on its shelf, laid out in the art's design space (the same
/// numbers the game uses: shelf anchor 554 below the mouth).
class _Bottle extends StatelessWidget {
  const _Bottle({
    required this.look,
    required this.renderer,
    required this.layers,
    required this.corked,
  });

  final Look look;
  final LiquidRenderer renderer;
  final List<LiquidLayer> layers;
  final bool corked;

  static const _shelfSize = Size(300, 140);
  static const _shelfAnchor = Offset(150, 46);
  static const _shelfBelowMouth = 554.0;

  @override
  Widget build(BuildContext context) {
    final jar = look.jar;
    final shelfTop = jar.neckTop + _shelfBelowMouth - _shelfAnchor.dy;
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
            top: 0,
            width: jar.width,
            height: jar.height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/images/${jar.backKey}'),
                CustomPaint(
                  painter: _LiquidPainter(renderer: renderer, layers: layers),
                ),
                Image.asset('assets/images/${jar.frontKey}'),
                if (corked) CustomPaint(painter: _CorkPainter(look)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter({required this.renderer, required this.layers});

  final LiquidRenderer renderer;
  final List<LiquidLayer> layers;

  @override
  void paint(Canvas canvas, Size size) => renderer.paint(canvas, layers);

  @override
  bool shouldRepaint(_LiquidPainter old) =>
      old.renderer != renderer || old.layers != layers;
}

class _CorkPainter extends CustomPainter {
  _CorkPainter(this.look);

  final Look look;

  @override
  void paint(Canvas canvas, Size size) => look.cork.paint(canvas, look.jar);

  @override
  bool shouldRepaint(_CorkPainter old) => old.look != look;
}
