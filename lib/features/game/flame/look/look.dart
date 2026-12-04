import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/game/flame/look/jar_spec.dart';
import 'package:tint_tangle/features/game/flame/render/liquid_renderer.dart';

export 'jar_spec.dart';

/// How liquid is shaded. The colour palette is separate and never changes
/// (ADR-0003, D11); a style only changes the finish.
abstract class LiquidStyle {
  const LiquidStyle(this.id);

  final String id;

  LiquidRenderer createRenderer(JarSpec jar);
}

/// Today's glossy cylinder.
class GlossyLiquid extends LiquidStyle {
  const GlossyLiquid() : super('liquid.glossy');

  @override
  LiquidRenderer createRenderer(JarSpec jar) => LiquidRenderer(jar);
}

/// The stopper drawn on a finished bottle.
abstract class CorkStyle {
  const CorkStyle(this.id);

  final String id;

  void paint(Canvas canvas, JarSpec jar);
}

/// Today's wooden cork with a shine line.
class WoodCork extends CorkStyle {
  const WoodCork() : super('cork.wood');

  static final Map<JarSpec, Paint> _paints = {};
  static final Paint _shine = Paint()..color = const Color(0x40FFFFFF);

  @override
  void paint(Canvas canvas, JarSpec jar) {
    final r = jar.corkRect;
    final wood = _paints.putIfAbsent(
      jar,
      () => Paint()
        ..shader = Gradient.linear(
          Offset(0, r.top),
          Offset(0, r.bottom),
          const [Color(0xFFE3B779), Color(0xFFB4824A), Color(0xFF8A5E32)],
          const [0, 0.5, 1],
        ),
    );
    canvas
      ..drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), wood)
      ..drawRRect(
        RRect.fromLTRBR(
          r.left + 8,
          r.top + 6,
          r.right - 8,
          r.top + 14,
          const Radius.circular(4),
        ),
        _shine,
      );
  }
}

/// How the falling stream looks.
class PourStyle extends Equatable {
  const PourStyle({
    required this.id,
    this.shineOpacity = 0.35,
    this.splash = true,
  });

  static const standard = PourStyle(id: 'pour.stream');

  final String id;

  /// Opacity of the highlight line along the stream.
  final double shineOpacity;

  /// Droplets where the stream lands (always off with reduce motion).
  final bool splash;

  @override
  List<Object?> get props => [id, shineOpacity, splash];
}

/// What each bottle stands on.
class ShelfStyle extends Equatable {
  const ShelfStyle({required this.id, required this.imageKey});

  static const standard = ShelfStyle(
    id: 'shelf.pedestal',
    imageKey: 'bottles/pedestal.png',
  );

  final String id;
  final String imageKey;

  @override
  List<Object?> get props => [id, imageKey];
}

/// Everything equipped, resolved once and handed to the game (D12).
/// Components never read prefs or the catalog themselves.
class Look extends Equatable {
  const Look({
    this.jar = JarSpec.flask,
    this.liquid = const GlossyLiquid(),
    this.cork = const WoodCork(),
    this.pour = PourStyle.standard,
    this.shelf = ShelfStyle.standard,
    this.backgroundKey = defaultBackgroundKey,
  });

  static const defaultBackgroundKey = 'backgrounds/bg_lab.png';
  static const standard = Look();

  final JarSpec jar;
  final LiquidStyle liquid;
  final CorkStyle cork;
  final PourStyle pour;
  final ShelfStyle shelf;

  /// Flame image key of the backdrop.
  final String backgroundKey;

  /// Image keys the game must load before drawing.
  List<String> get imageKeys => [
    backgroundKey,
    jar.backKey,
    jar.frontKey,
    shelf.imageKey,
  ];

  @override
  List<Object?> get props => [
    jar,
    liquid.id,
    cork.id,
    pour,
    shelf,
    backgroundKey,
  ];
}

/// Builds a [Look] from equipped catalog ids (slot -> id). Unknown or
/// missing ids fall back to the default for that slot, so a retired or
/// not-yet-shipped item can never break the game.
class LookResolver {
  const LookResolver({
    this.jars = const {'jar.flask': JarSpec.flask},
    this.liquids = const {'liquid.glossy': GlossyLiquid()},
    this.corks = const {'cork.wood': WoodCork()},
    this.pours = const {'pour.stream': PourStyle.standard},
    this.shelves = const {'shelf.pedestal': ShelfStyle.standard},
  });

  final Map<String, JarSpec> jars;
  final Map<String, LiquidStyle> liquids;
  final Map<String, CorkStyle> corks;
  final Map<String, PourStyle> pours;
  final Map<String, ShelfStyle> shelves;

  Look resolve(Map<String, String> equipped) {
    const d = Look.standard;
    final bg = equipped['background'];
    return Look(
      jar: jars[equipped['jar']] ?? d.jar,
      liquid: liquids[equipped['liquid']] ?? d.liquid,
      cork: corks[equipped['cork']] ?? d.cork,
      pour: pours[equipped['pour']] ?? d.pour,
      shelf: shelves[equipped['shelf']] ?? d.shelf,
      // Backgrounds follow one naming rule (asset_gen writes bg_<name>.png).
      backgroundKey: bg != null && bg.startsWith('bg.')
          ? 'backgrounds/bg_${bg.substring(3)}.png'
          : d.backgroundKey,
    );
  }
}
