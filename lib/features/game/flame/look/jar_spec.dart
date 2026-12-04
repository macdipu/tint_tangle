import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/game/flame/render/bottle_geometry.dart';

/// One jar shape as data (design §3, ADR-0003 D12): the numbers that shape
/// the glass and the liquid column, plus the glass art. Renderers and the
/// bottle component read a JarSpec instead of constants, so a new jar is a
/// new JSON file and generated art, not new code.
///
/// Cosmetics never change gameplay (D11): every jar holds
/// [BottleGeometry.layerCount] layers and keeps the touch target of the
/// default flask.
class JarSpec extends Equatable {
  const JarSpec({
    required this.id,
    required this.backKey,
    required this.frontKey,
    this.width = 256,
    this.height = 640,
    this.bodyLeft = BottleGeometry.bodyLeft,
    this.bodyRight = BottleGeometry.bodyRight,
    this.bottom = BottleGeometry.bottom,
    this.cornerRadius = BottleGeometry.cornerRadius,
    this.neckLeft = BottleGeometry.neckLeft,
    this.neckRight = BottleGeometry.neckRight,
    this.neckTop = BottleGeometry.neckTop,
    this.shoulderStart = BottleGeometry.shoulderStart,
    this.shoulderEnd = BottleGeometry.shoulderEnd,
    this.liquidLeft = BottleGeometry.liquidLeft,
    this.liquidRight = BottleGeometry.liquidRight,
    this.liquidBottom = BottleGeometry.liquidBottom,
    this.liquidTop = BottleGeometry.liquidTop,
    this.surfaceRadiusY = BottleGeometry.surfaceRadiusY,
    this.corkRect = const Rect.fromLTRB(80, 20, 176, 62),
    this.glassTint = defaultTint,
    this.ribs = 0,
    this.sodaGlass = false,
  });

  factory JarSpec.fromJson(Map<String, Object?> json) {
    double n(String key, double fallback) =>
        (json[key] as num?)?.toDouble() ?? fallback;
    const d = flask;
    final cork = json['cork'];
    return JarSpec(
      id: json['id']! as String,
      backKey: json['back']! as String,
      frontKey: json['front']! as String,
      width: n('width', d.width),
      height: n('height', d.height),
      bodyLeft: n('bodyLeft', d.bodyLeft),
      bodyRight: n('bodyRight', d.bodyRight),
      bottom: n('bottom', d.bottom),
      cornerRadius: n('cornerRadius', d.cornerRadius),
      neckLeft: n('neckLeft', d.neckLeft),
      neckRight: n('neckRight', d.neckRight),
      neckTop: n('neckTop', d.neckTop),
      shoulderStart: n('shoulderStart', d.shoulderStart),
      shoulderEnd: n('shoulderEnd', d.shoulderEnd),
      liquidLeft: n('liquidLeft', d.liquidLeft),
      liquidRight: n('liquidRight', d.liquidRight),
      liquidBottom: n('liquidBottom', d.liquidBottom),
      liquidTop: n('liquidTop', d.liquidTop),
      surfaceRadiusY: n('surfaceRadiusY', d.surfaceRadiusY),
      corkRect: cork is List && cork.length == 4
          ? Rect.fromLTRB(
              (cork[0] as num).toDouble(),
              (cork[1] as num).toDouble(),
              (cork[2] as num).toDouble(),
              (cork[3] as num).toDouble(),
            )
          : d.corkRect,
      glassTint: json['glassTint'] is String
          ? Color(int.parse(json['glassTint']! as String))
          : d.glassTint,
      ribs: (json['ribs'] as num?)?.toInt() ?? d.ribs,
      sodaGlass: json['sodaGlass'] as bool? ?? d.sodaGlass,
    );
  }

  /// The cool blue-white of plain glass.
  static const defaultTint = Color(0xFFB9C8FF);

  /// Today's flask: the free default jar.
  static const flask = JarSpec(
    id: 'jar.flask',
    backKey: 'bottles/bottle_back.png',
    frontKey: 'bottles/bottle_front.png',
  );

  /// A wide-mouthed apothecary jar: short neck, broad round body. Same
  /// size, mouth height and base as the flask, so shelves and layout fit.
  static const apothecary = JarSpec(
    id: 'jar.apothecary',
    backKey: 'bottles/apothecary_back.png',
    frontKey: 'bottles/apothecary_front.png',
    bodyLeft: 14,
    bodyRight: 242,
    cornerRadius: 96,
    neckLeft: 66,
    neckRight: 190,
    shoulderStart: 96,
    shoulderEnd: 226,
    liquidLeft: 28,
    liquidRight: 228,
    liquidTop: 222,
    surfaceRadiusY: 14,
    corkRect: Rect.fromLTRB(56, 16, 200, 60),
  );

  /// A round-bellied flask with a slim neck and long sloping shoulders.
  static const round = JarSpec(
    id: 'jar.round',
    backKey: 'bottles/round_back.png',
    frontKey: 'bottles/round_front.png',
    bodyLeft: 20,
    bodyRight: 236,
    cornerRadius: 80,
    neckLeft: 98,
    neckRight: 158,
    shoulderStart: 140,
    shoulderEnd: 290,
    liquidLeft: 34,
    liquidRight: 222,
    liquidTop: 290,
    corkRect: Rect.fromLTRB(90, 18, 166, 60),
  );

  /// A tall test tube: straight sides and a fully round bottom.
  static const tube = JarSpec(
    id: 'jar.tube',
    backKey: 'bottles/tube_back.png',
    frontKey: 'bottles/tube_front.png',
    bodyLeft: 56,
    bodyRight: 200,
    cornerRadius: 72,
    neckLeft: 62,
    neckRight: 194,
    shoulderStart: 120,
    shoulderEnd: 160,
    liquidLeft: 68,
    liquidRight: 188,
    surfaceRadiusY: 10,
    corkRect: Rect.fromLTRB(54, 18, 202, 60),
  );

  /// An original soda-style bottle: green-tinted ribbed glass, straight
  /// sides and a gentle shoulder, made for a crown cap. No label, so the
  /// colours stay readable.
  static const fizz = JarSpec(
    id: 'jar.fizz',
    backKey: 'bottles/fizz_back.png',
    frontKey: 'bottles/fizz_front.png',
    bodyLeft: 40,
    bodyRight: 216,
    cornerRadius: 64,
    neckLeft: 96,
    neckRight: 160,
    shoulderStart: 150,
    shoulderEnd: 290,
    liquidLeft: 52,
    liquidRight: 204,
    liquidTop: 290,
    corkRect: Rect.fromLTRB(86, 22, 170, 60),
    glassTint: Color(0xFF2FB36A),
    ribs: 7,
    sodaGlass: true,
  );

  /// Every jar the game can draw, by catalog id.
  static const Map<String, JarSpec> all = {
    'jar.flask': flask,
    'jar.apothecary': apothecary,
    'jar.round': round,
    'jar.tube': tube,
    'jar.fizz': fizz,
  };

  final String id;

  /// Flame image keys of the glass behind and in front of the liquid.
  final String backKey;
  final String frontKey;

  /// Design space of the art.
  final double width;
  final double height;

  final double bodyLeft;
  final double bodyRight;
  final double bottom;
  final double cornerRadius;
  final double neckLeft;
  final double neckRight;
  final double neckTop;
  final double shoulderStart;
  final double shoulderEnd;

  /// Liquid column inside the glass, holding [layerCount] layers when full.
  final double liquidLeft;
  final double liquidRight;
  final double liquidBottom;
  final double liquidTop;

  /// Vertical squash of liquid surfaces (the 3D top-down look).
  final double surfaceRadiusY;

  /// Where the cork sits on a finished bottle.
  final Rect corkRect;

  /// Colour of the glass itself (art only).
  final Color glassTint;

  /// Vertical ribs moulded into the body (art only).
  final int ribs;

  /// Classic returnable-bottle details (art only): a bead under the lip
  /// for a crown cap, ribs that run up the shoulder and a heavy base.
  final bool sodaGlass;

  /// Capacity is fixed for every jar (D11).
  static const int layerCount = BottleGeometry.layerCount;

  Size get designSize => Size(width, height);
  double get layerHeight => (liquidBottom - liquidTop) / layerCount;
  double get columnCenterX => (liquidLeft + liquidRight) / 2;
  double get columnRadiusX => (liquidRight - liquidLeft) / 2;
  double get columnMidY => (liquidTop + liquidBottom) / 2;

  /// Half the mouth width: the lip the bottle tilts on when pouring.
  double get lipHalf => (neckRight - neckLeft) / 2;

  static final Map<JarSpec, Path> _glass = {};
  static final Map<JarSpec, Path> _inside = {};

  /// The glass outline, built once per jar.
  Path get glass => _glass.putIfAbsent(this, _glassPath);

  /// Inside of the glass where liquid can be, built once per jar.
  Path get inside => _inside.putIfAbsent(this, _insidePath);

  /// Neck, curved shoulders, straight body, round base.
  Path _glassPath() => Path()
    ..moveTo(neckLeft, neckTop)
    ..lineTo(neckLeft, shoulderStart)
    ..cubicTo(
      neckLeft,
      shoulderStart + 52,
      bodyLeft,
      shoulderEnd - 56,
      bodyLeft,
      shoulderEnd,
    )
    ..lineTo(bodyLeft, bottom - cornerRadius)
    ..quadraticBezierTo(bodyLeft, bottom, bodyLeft + cornerRadius, bottom)
    ..lineTo(bodyRight - cornerRadius, bottom)
    ..quadraticBezierTo(bodyRight, bottom, bodyRight, bottom - cornerRadius)
    ..lineTo(bodyRight, shoulderEnd)
    ..cubicTo(
      bodyRight,
      shoulderEnd - 56,
      neckRight,
      shoulderStart + 52,
      neckRight,
      shoulderStart,
    )
    ..lineTo(neckRight, neckTop)
    ..close();

  /// The liquid column, rounded at the base, narrowing through the
  /// shoulders into the neck.
  Path _insidePath() {
    final inset = liquidLeft - bodyLeft;
    final left = liquidLeft;
    final right = liquidRight;
    final base = liquidBottom + surfaceRadiusY;
    final r = cornerRadius - inset;
    final neckL = neckLeft + 8;
    final neckR = neckRight - 8;
    final top = neckTop + 6;
    return Path()
      ..moveTo(neckL, top)
      ..lineTo(neckL, shoulderStart)
      ..cubicTo(
        neckL,
        shoulderStart + 52,
        left,
        shoulderEnd - 56,
        left,
        shoulderEnd,
      )
      ..lineTo(left, base - r)
      ..quadraticBezierTo(left, base, left + r, base)
      ..lineTo(right - r, base)
      ..quadraticBezierTo(right, base, right, base - r)
      ..lineTo(right, shoulderEnd)
      ..cubicTo(
        right,
        shoulderEnd - 56,
        neckR,
        shoulderStart + 52,
        neckR,
        shoulderStart,
      )
      ..lineTo(neckR, top)
      ..close();
  }

  @override
  List<Object?> get props => [
    id,
    backKey,
    frontKey,
    width,
    height,
    bodyLeft,
    bodyRight,
    bottom,
    cornerRadius,
    neckLeft,
    neckRight,
    neckTop,
    shoulderStart,
    shoulderEnd,
    liquidLeft,
    liquidRight,
    liquidBottom,
    liquidTop,
    surfaceRadiusY,
    corkRect,
    glassTint,
    ribs,
    sodaGlass,
  ];
}
