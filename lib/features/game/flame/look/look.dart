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

/// Soft matte liquid (same palette, no gloss band).
class VelvetLiquid extends LiquidStyle {
  const VelvetLiquid() : super('liquid.velvet');

  @override
  LiquidRenderer createRenderer(JarSpec jar) => LiquidRenderer(jar, true);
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

/// A red wax seal that drips down the neck.
class WaxSeal extends CorkStyle {
  const WaxSeal() : super('cork.wax');

  static final Map<JarSpec, (Path, Paint)> _cache = {};
  static final Paint _shine = Paint()..color = const Color(0x55FFFFFF);
  static final Paint _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = const Color(0x99400010);

  static (Path, Paint) _build(JarSpec jar) {
    final r = jar.corkRect;
    final w = r.width;
    // A domed cap, with two drips running down the neck.
    final path = Path()
      ..moveTo(r.left, r.bottom - 6)
      ..lineTo(r.left, r.top + 16)
      ..quadraticBezierTo(r.left, r.top, r.left + 16, r.top)
      ..lineTo(r.right - 16, r.top)
      ..quadraticBezierTo(r.right, r.top, r.right, r.top + 16)
      ..lineTo(r.right, r.bottom + 4)
      ..quadraticBezierTo(r.right, r.bottom + 30, r.right - 9, r.bottom + 30)
      ..quadraticBezierTo(r.right - 18, r.bottom + 30, r.right - 18, r.bottom)
      ..lineTo(r.left + w * 0.38, r.bottom)
      ..lineTo(r.left + w * 0.38, r.bottom + 14)
      ..quadraticBezierTo(
        r.left + w * 0.38,
        r.bottom + 46,
        r.left + w * 0.3,
        r.bottom + 46,
      )
      ..quadraticBezierTo(
        r.left + w * 0.22,
        r.bottom + 46,
        r.left + w * 0.22,
        r.bottom + 14,
      )
      ..lineTo(r.left + w * 0.22, r.bottom)
      ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - 6)
      ..close();
    final paint = Paint()
      ..shader = Gradient.linear(
        Offset(r.left, r.top),
        Offset(r.right, r.bottom + 40),
        const [Color(0xFFE2453F), Color(0xFFB0192A), Color(0xFF6E0A1C)],
        const [0, 0.55, 1],
      );
    return (path, paint);
  }

  @override
  void paint(Canvas canvas, JarSpec jar) {
    final (path, wax) = _cache.putIfAbsent(jar, () => _build(jar));
    final r = jar.corkRect;
    canvas
      ..drawPath(path, wax)
      ..drawPath(path, _edge)
      ..drawRRect(
        RRect.fromLTRBR(
          r.left + 12,
          r.top + 7,
          r.left + r.width * 0.55,
          r.top + 15,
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
    this.widthScale = 1,
    this.glow = false,
  });

  static const standard = PourStyle(id: 'pour.stream');

  /// A wide glossy ribbon with a soft glow and no splash.
  static const silk = PourStyle(
    id: 'pour.silk',
    shineOpacity: 0.7,
    splash: false,
    widthScale: 1.45,
    glow: true,
  );

  final String id;

  /// Opacity of the highlight line along the stream.
  final double shineOpacity;

  /// Droplets where the stream lands (always off with reduce motion).
  final bool splash;

  /// Stream width relative to the standard stream.
  final double widthScale;

  /// Soft coloured halo around the stream.
  final bool glow;

  @override
  List<Object?> get props => [id, shineOpacity, splash, widthScale, glow];
}

/// What each bottle stands on.
class ShelfStyle extends Equatable {
  const ShelfStyle({required this.id, required this.imageKey});

  static const standard = ShelfStyle(
    id: 'shelf.pedestal',
    imageKey: 'bottles/pedestal.png',
  );

  /// Carved stone pedestal.
  static const stone = ShelfStyle(
    id: 'shelf.stone',
    imageKey: 'bottles/pedestal_stone.png',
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
    this.jars = JarSpec.all,
    this.liquids = const {
      'liquid.glossy': GlossyLiquid(),
      'liquid.velvet': VelvetLiquid(),
    },
    this.corks = const {'cork.wood': WoodCork(), 'cork.wax': WaxSeal()},
    this.pours = const {
      'pour.stream': PourStyle.standard,
      'pour.silk': PourStyle.silk,
    },
    this.shelves = const {
      'shelf.pedestal': ShelfStyle.standard,
      'shelf.stone': ShelfStyle.stone,
    },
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
