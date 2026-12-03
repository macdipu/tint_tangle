import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:tint_tangle/features/game/flame/tint_tangle_game.dart';

/// Full-screen lab backdrop, scaled to cover the screen.
class BackgroundComponent extends Component
    with HasGameReference<TintTangleGame> {
  BackgroundComponent({required this.image}) : super(priority: -100);

  final Image image;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void render(Canvas canvas) {
    final w = game.size.x;
    final h = game.size.y;
    final scale = math.max(w / image.width, h / image.height);
    final dw = image.width * scale;
    final dh = image.height * scale;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH((w - dw) / 2, (h - dh) / 2, dw, dh),
      _paint,
    );
  }
}
