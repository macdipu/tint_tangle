import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_sounds.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_sounds_scope.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_target.dart';

/// Coins or stars that fly from a source to a counter along curved paths,
/// leaving sparkles, with a (capped) sound per piece. The counter counts up
/// as each piece lands.
///
/// Use [RewardBurst.show]: it holds [amount] on the target (the widget
/// itself only releases it, piece by piece) and runs in the root [Overlay],
/// so the flight survives the popup or page it started from closing. Grant
/// the reward (update the balance) when you call it or from [onComplete];
/// the counter holds the flying amount back either way.
class RewardBurst extends StatefulWidget {
  const RewardBurst({
    required this.kind,
    required this.amount,
    required this.from,
    required this.target,
    required this.sounds,
    this.onComplete,
    this.maxPieces = 10,
    this.maxSounds = 6,
    super.key,
  });

  final RewardKind kind;
  final int amount;

  /// Where pieces start, in global coordinates. For a point use
  /// `Rect.fromCircle(center: point, radius: 0)`.
  final Rect from;
  final RewardTarget target;
  final RewardSounds sounds;

  /// Called exactly once: when the last piece lands, or soon after the burst
  /// is torn down early.
  final VoidCallback? onComplete;

  /// Pieces on screen; a big amount is split between them.
  final int maxPieces;

  /// Landing sounds stop after this many, so 50 coins do not become noise.
  final int maxSounds;

  /// Flies [amount] of [kind] from [from] to [target], or to the counter
  /// that registered last for [kind]. Completes (and calls [onComplete])
  /// once all pieces have landed.
  ///
  /// With reduced motion, no counter on screen or nothing to fly, it plays
  /// one sound and completes at once; the counter updates on its own.
  static Future<void> show(
    BuildContext context, {
    required RewardKind kind,
    required int amount,
    required Rect from,
    RewardTarget? target,
    VoidCallback? onComplete,
  }) {
    final completer = Completer<void>();
    void complete() {
      if (completer.isCompleted) return;
      completer.complete();
      onComplete?.call();
    }

    final sounds = RewardSoundsScope.of(context);
    final to = target ?? RewardTarget.active(kind);
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (amount <= 0) {
      scheduleMicrotask(complete);
      return completer.future;
    }
    if (GameMotion.reduced(context) ||
        to == null ||
        to.globalRect == null ||
        overlay == null) {
      sounds.play(kind);
      scheduleMicrotask(complete);
      return completer.future;
    }

    // Held before the entry builds: holding during build would rebuild the
    // counter mid-frame, and holding later lets it flash the new balance.
    to.hold(amount);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => RewardBurst(
        kind: kind,
        amount: amount,
        from: from,
        target: to,
        sounds: sounds,
        onComplete: () {
          // When the whole overlay was torn down the entry is already gone
          // and cannot be removed or disposed; just report completion.
          if (entry.mounted) {
            entry
              ..remove()
              ..dispose();
          }
          complete();
        },
      ),
    );
    overlay.insert(entry);
    return completer.future;
  }

  @override
  State<RewardBurst> createState() => _RewardBurstState();
}

class _RewardBurstState extends State<RewardBurst>
    with SingleTickerProviderStateMixin {
  static const _flightMs = 720;
  static const _staggerMs = 70;
  static const _pieceSize = 30.0;

  late final int _count = math.max(
    1,
    math.min(widget.amount, widget.maxPieces),
  );
  late final List<int> _chunks = _split(widget.amount, _count);
  late final int _totalMs = _staggerMs * (_count - 1) + _flightMs;
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _totalMs),
  );
  late final RewardTarget _target = widget.target;

  final List<Offset> _starts = [];
  final List<double> _bends = [];
  Offset _end = Offset.zero;
  bool _ready = false;
  int _landed = 0;
  int _sounds = 0;
  bool _finished = false;
  late final _SparklePainter _sparkles = _SparklePainter(this);

  @override
  void initState() {
    super.initState();
    _clock
      ..addListener(_tick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  /// Splits [amount] into [n] near-equal shares that sum to [amount].
  static List<int> _split(int amount, int n) {
    final base = amount ~/ n;
    final extra = amount % n;
    return [for (var i = 0; i < n; i++) base + (i < extra ? 1 : 0)];
  }

  void _start() {
    if (!mounted || _finished) return;
    final box = context.findRenderObject();
    final end = _targetLocal();
    if (box is! RenderBox || !box.hasSize || end == null) {
      _finish();
      return;
    }
    final from = widget.from;
    final source = box.globalToLocal(from.center);
    final spread = math.min(from.shortestSide / 2, 28);
    for (var i = 0; i < _count; i++) {
      // Golden-angle spiral: even, deterministic scatter around the source.
      final angle = i * 2.39996;
      final reach = spread * (0.35 + 0.65 * ((i * 0.618) % 1));
      _starts.add(
        source + Offset(math.cos(angle) * reach, math.sin(angle) * reach),
      );
      _bends.add((i.isEven ? 1 : -1) * (0.18 + 0.14 * ((i * 0.382) % 1)));
    }
    _end = end;
    setState(() => _ready = true);
    _clock.forward();
  }

  Offset? _targetLocal() {
    final rect = _target.globalRect;
    final box = context.findRenderObject();
    if (rect == null || box is! RenderBox || !box.hasSize) return null;
    return box.globalToLocal(rect.center);
  }

  double get _elapsedMs => _clock.value * _totalMs;

  /// Flight progress 0..1 of piece [i]; 0 before launch.
  double _progress(int i) =>
      ((_elapsedMs - i * _staggerMs) / _flightMs).clamp(0.0, 1.0);

  /// Position of piece [i] at progress [p]: a quadratic curve that bows to
  /// alternate sides and lifts a little, so pieces fan out instead of
  /// travelling in a single line.
  Offset _at(int i, double p) {
    final a = _starts[i];
    final delta = _end - a;
    final normal = Offset(-delta.dy, delta.dx);
    final control = a + delta * 0.5 + normal * _bends[i] + const Offset(0, -40);
    final t = Curves.easeInOutCubic.transform(p);
    final u = 1 - t;
    return a * (u * u) + control * (2 * u * t) + _end * (t * t);
  }

  void _tick() {
    // The counter may move (layout, scrolling); follow it while it exists.
    if (mounted) _end = _targetLocal() ?? _end;
    while (_landed < _count && _progress(_landed) >= 1) {
      _land(_landed++);
    }
  }

  void _land(int i) {
    _target.release(_chunks[i]);
    if (_sounds < widget.maxSounds) {
      _sounds++;
      widget.sounds.play(widget.kind);
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _releaseRest();
    widget.onComplete?.call();
  }

  void _releaseRest() {
    while (_landed < _count) {
      _target.release(_chunks[_landed++]);
    }
  }

  @override
  void dispose() {
    if (!_finished) {
      _finished = true;
      final onComplete = widget.onComplete;
      // Torn down mid-flight. Releasing now would rebuild the counter while
      // the tree is locked, so the rest is handed over after this frame.
      scheduleMicrotask(() {
        _releaseRest();
        onComplete?.call();
      });
    }
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox.expand(
        child: !_ready
            ? null
            : AnimatedBuilder(
                animation: _clock,
                builder: (context, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _sparkles)),
                    for (var i = 0; i < _count; i++) ..._piece(i),
                  ],
                ),
              ),
      ),
    );
  }

  Iterable<Widget> _piece(int i) sync* {
    final p = _progress(i);
    if (p <= 0 || p >= 1) return;
    final pos = _at(i, p);
    // Pops out bigger, then shrinks into the counter icon.
    final scale = p < 0.15
        ? 0.4 + 0.75 * (p / 0.15)
        : 1.15 - 0.4 * ((p - 0.15) / 0.85);
    final size = _pieceSize * scale;
    yield Positioned(
      left: pos.dx - size / 2,
      top: pos.dy - size / 2,
      width: size,
      height: size,
      child: Image.asset(
        widget.kind.asset,
        excludeFromSemantics: true,
        gaplessPlayback: true,
      ),
    );
  }
}

/// Sparkle trails behind flying pieces and a small flash where each lands.
/// Paints, path and colours are made once; paint() only moves the canvas.
class _SparklePainter extends CustomPainter {
  _SparklePainter(this._burst) : super(repaint: _burst._clock);

  final _RewardBurstState _burst;
  final Paint _paint = Paint();

  static const _flashMs = 260.0;
  static final Path _star = _unitSparkle();
  static final List<Color> _shades = [
    for (var i = 0; i <= 8; i++) Color.fromARGB(255 * i ~/ 8, 255, 246, 196),
  ];

  static Path _unitSparkle() => Path()
    ..moveTo(0, -1)
    ..quadraticBezierTo(0, 0, 1, 0)
    ..quadraticBezierTo(0, 0, 0, 1)
    ..quadraticBezierTo(0, 0, -1, 0)
    ..quadraticBezierTo(0, 0, 0, -1)
    ..close();

  void _draw(Canvas canvas, Offset at, double radius, double opacity) {
    if (radius <= 0 || opacity <= 0) return;
    _paint.color = _shades[(opacity.clamp(0.0, 1.0) * 8).round()];
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(radius)
      ..drawPath(_star, _paint)
      ..restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final b = _burst;
    for (var i = 0; i < b._count; i++) {
      final p = b._progress(i);
      if (p > 0 && p < 1) {
        for (var k = 1; k <= 3; k++) {
          final q = p - k * 0.05;
          if (q <= 0) break;
          _draw(canvas, b._at(i, q), 7.0 - k * 1.5, 0.9 - k * 0.22);
        }
      } else if (p >= 1) {
        final since =
            b._elapsedMs -
            (i * _RewardBurstState._staggerMs) -
            _RewardBurstState._flightMs;
        if (since > _flashMs) continue;
        final f = since / _flashMs;
        for (var k = 0; k < 4; k++) {
          final a = k * math.pi / 2 + i * 0.7;
          final reach = 8 + 18 * f;
          _draw(
            canvas,
            b._end.translate(math.cos(a) * reach, math.sin(a) * reach),
            6 * (1 - f),
            1 - f,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) => false;
}
