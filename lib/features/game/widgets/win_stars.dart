import 'package:flutter/widgets.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Three star slots; the earned ones stamp in one by one (drop in big, land
/// with a small overshoot) after the panel has popped in. [onStamp] fires as
/// each earned star lands (play the star sound there), [onDone] once all
/// have. Reduced motion shows them at once with a single [onStamp].
class WinStars extends StatefulWidget {
  const WinStars({
    required this.stars,
    this.onStamp,
    this.onDone,
    this.size = 64,
    super.key,
  });

  /// Earned stars, 0 to 3.
  final int stars;
  final VoidCallback? onStamp;
  final VoidCallback? onDone;
  final double size;

  static const startDelay = Duration(milliseconds: 300);
  static const stampGap = Duration(milliseconds: 350);
  static const stampLength = Duration(milliseconds: 300);

  /// Time from first build until the last earned star has landed.
  static Duration total(int stars) =>
      startDelay + stampGap * (stars.clamp(1, 3) - 1) + stampLength;

  static const _filled = 'assets/images/icons/icon_star.png';
  static const _empty = 'assets/images/icons/icon_star_empty.png';

  @override
  State<WinStars> createState() => _WinStarsState();
}

class _WinStarsState extends State<WinStars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: WinStars.total(widget.stars),
  );
  late final int _earned = widget.stars.clamp(0, 3);
  final List<Animation<double>> _scales = [];
  final List<Animation<double>> _fades = [];
  int _landed = 0;
  bool _started = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final totalMs = _clock.duration!.inMilliseconds;
    for (var i = 0; i < _earned; i++) {
      final start =
          (WinStars.startDelay + WinStars.stampGap * i).inMilliseconds /
          totalMs;
      final end = start + WinStars.stampLength.inMilliseconds / totalMs;
      final interval = Interval(start, end.clamp(0.0, 1.0));
      _scales.add(
        Tween<double>(begin: 2.2, end: 1).animate(
          CurvedAnimation(
            parent: _clock,
            curve: interval,
          ).drive(CurveTween(curve: Curves.easeOutBack)),
        ),
      );
      _fades.add(
        CurvedAnimation(
          parent: _clock,
          curve: Interval(start, (start + (end - start) * 0.4).clamp(0.0, 1.0)),
        ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (GameMotion.reduced(context) || _earned == 0) {
      _clock.value = 1;
      if (_earned > 0) widget.onStamp?.call();
      _landed = _earned;
      // Callbacks may set state above; never during this build.
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    _clock
      ..addListener(_tick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      })
      ..forward();
  }

  void _tick() {
    final elapsed = _clock.value * _clock.duration!.inMilliseconds;
    while (_landed < _earned &&
        elapsed >=
            (WinStars.startDelay +
                    WinStars.stampGap * _landed +
                    WinStars.stampLength * 0.6)
                .inMilliseconds) {
      _landed++;
      widget.onStamp?.call();
    }
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone?.call();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      label: context.l10n.winStarsSemantics(widget.stars),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              // The middle star sits higher, like a podium.
              padding: EdgeInsets.only(
                left: 4,
                right: 4,
                bottom: i == 1 ? size * 0.2 : 0,
              ),
              child: SizedBox.square(
                dimension: size,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: Image.asset(WinStars._empty)),
                    if (i < _earned)
                      Positioned.fill(
                        child: FadeTransition(
                          opacity: _fades[i],
                          child: ScaleTransition(
                            scale: _scales[i],
                            child: Image.asset(WinStars._filled),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
