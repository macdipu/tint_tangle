import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/motion/game_motion.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_request.dart';

/// Shows [GameToast]s over [child]: one at a time, dropping in from the
/// top below the HUD, hiding by themselves. The newest toast replaces the
/// current one.
///
/// Mount it once above the navigator (MaterialApp `builder`) so a toast
/// outlives the page that showed it without touching that page again:
/// the action is skipped when the page that showed it is gone.
class GameToastHost extends StatefulWidget {
  const GameToastHost({
    required this.child,
    this.topInset = defaultTopInset,
    super.key,
  });

  final Widget child;

  /// Gap below the safe area, so toasts sit under the game HUD (level
  /// ribbon and its Moves / Par line) and well above the board's centre.
  final double topInset;

  static const double defaultTopInset = 92;
  static const slideDuration = Duration(milliseconds: 260);

  /// The host above [context], or null.
  static GameToastHostState? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_GameToastScope>()?.state;

  @override
  State<GameToastHost> createState() => GameToastHostState();
}

class GameToastHostState extends State<GameToastHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration: GameToastHost.slideDuration,
  );
  late final Animation<Offset> _offset = _drop.drive(
    Tween(
      begin: const Offset(0, -1.4),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOutBack)),
  );

  GameToastRequest? _current;
  int _serial = 0;
  Timer? _timer;

  /// The toast on screen, if any.
  GameToastRequest? get current => _current;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _drop.duration = GameMotion.duration(context, GameToastHost.slideDuration);
  }

  /// Shows [request], replacing whatever is on screen.
  void show(GameToastRequest request) {
    if (!mounted) return;
    _timer?.cancel();
    setState(() {
      _current = request;
      _serial++;
    });
    _drop.forward(from: 0);
    _timer = Timer(request.effectiveDuration, hide);
  }

  /// Slides the current toast out.
  void hide() {
    _timer?.cancel();
    _timer = null;
    if (!mounted || _current == null) return;
    final serial = _serial;
    unawaited(
      _drop.reverse().then((_) {
        // A newer toast may have arrived while this one slid away.
        if (mounted && serial == _serial) setState(() => _current = null);
      }),
    );
  }

  void _runAction(GameToastRequest request) {
    hide();
    final owner = request.owner;
    if (owner != null && !owner.mounted) return;
    request.onAction?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _drop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final request = _current;
    return _GameToastScope(
      state: this,
      child: Stack(
        children: [
          widget.child,
          if (request != null)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                minimum: const EdgeInsets.symmetric(horizontal: 12),
                child: Padding(
                  padding: EdgeInsets.only(top: widget.topInset),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SlideTransition(
                      position: _offset,
                      child: FadeTransition(
                        opacity: _drop,
                        child: GameToast(
                          key: ValueKey(_serial),
                          message: request.message,
                          icon: request.icon,
                          actionLabel: request.actionLabel,
                          onAction: request.hasAction
                              ? () => _runAction(request)
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GameToastScope extends InheritedWidget {
  const _GameToastScope({required this.state, required super.child});

  final GameToastHostState state;

  // The state object never changes, and readers only call methods on it.
  @override
  bool updateShouldNotify(_GameToastScope oldWidget) => false;
}
