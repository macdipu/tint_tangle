import 'package:flutter/widgets.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/level_select/widgets/flask_geometry.dart';
import 'package:tint_tangle/features/level_select/widgets/flask_tile_painter.dart';
import 'package:tint_tangle/features/level_select/widgets/glow_pulse.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One level on a chapter shelf: a potion flask with the level number and
/// up to three stars under it.
class LevelTile extends StatelessWidget {
  const LevelTile({
    required this.level,
    required this.stars,
    required this.completed,
    required this.unlocked,
    required this.current,
    required this.boss,
    required this.size,
    required this.starHeight,
    required this.onTap,
    super.key,
  });

  final int level;
  final int stars;
  final bool completed;
  final bool unlocked;
  final bool current;
  final bool boss;
  final Size size;
  final double starHeight;
  final ValueChanged<int> onTap;

  static const starEmptyAsset = 'assets/images/icons/icon_star_empty.png';

  /// Liquid for a finished level. A stride of 5 (coprime with 12) walks
  /// the palette so neighbours never share a colour.
  static Color liquidFor(int level) =>
      TintPalette.liquid[(level * 5) % TintPalette.liquid.length];

  String get _semanticLabel {
    final parts = <String>[
      'Level $level',
      if (boss) 'boss',
      if (!unlocked) 'locked',
      if (current) 'current',
      if (completed) '$stars of 3 stars',
    ];
    return parts.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final flaskSize = Size(size.width, size.height - starHeight);
    final g = FlaskGeometry(flaskSize, boss: boss);

    Widget flask(Animation<double>? glow) => CustomPaint(
      size: flaskSize,
      painter: FlaskTilePainter(
        liquid: completed ? liquidFor(level) : null,
        locked: !unlocked,
        boss: boss,
        glow: glow,
      ),
    );

    final body = g.bodyRect;
    final number = Positioned.fromRect(
      rect: body.deflate(body.width * 0.12),
      child: FittedBox(
        child: Text(
          '$level',
          maxLines: 1,
          style: unlocked
              ? GameTextStyles.counter
              : GameTextStyles.counter.copyWith(color: GameColors.textMuted),
        ),
      ),
    );

    final tile = SizedBox.fromSize(
      size: size,
      child: Column(
        children: [
          SizedBox.fromSize(
            size: flaskSize,
            child: Stack(
              children: [
                if (current)
                  RepaintBoundary(
                    child: GlowPulse(builder: (_, pulse) => flask(pulse)),
                  )
                else
                  flask(null),
                number,
              ],
            ),
          ),
          SizedBox(
            height: starHeight,
            child: completed ? _Stars(stars: stars, size: starHeight) : null,
          ),
        ],
      ),
    );

    if (!unlocked) {
      return Semantics(
        label: _semanticLabel,
        excludeSemantics: true,
        child: tile,
      );
    }
    return GamePressable(
      semanticLabel: _semanticLabel,
      shadow: false,
      onPressed: () => onTap(level),
      child: tile,
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.stars, required this.size});

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var s = 1; s <= 3; s++)
          Image.asset(
            s <= stars ? RewardArt.star : LevelTile.starEmptyAsset,
            width: size,
            height: size,
          ),
      ],
    );
  }
}
