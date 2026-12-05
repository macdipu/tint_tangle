import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/pause_sheet.dart';

/// Pausing a level. The HUD button (through [builder]'s `pause`) and the
/// Android back button both open the pause sheet instead of leaving; back
/// while the sheet is up closes it. Once the level is won back leaves as
/// before (to the menu).
class GamePauseScope extends StatefulWidget {
  const GamePauseScope({
    required this.onMenu,
    required this.builder,
    this.onPausedChanged,
    this.skipOffer,
    this.onSkip,
    super.key,
  });

  /// The player chose Menu on the pause sheet.
  final VoidCallback onMenu;

  /// Told when the sheet opens (true) and closes (false), so the game loop
  /// can stop animating underneath.
  final ValueChanged<bool>? onPausedChanged;

  /// The skip the sheet may offer right now, or null for none. Asked each
  /// time the sheet opens (coins and the daily cap change).
  final SkipOffer? Function()? skipOffer;

  /// The player confirmed a skip.
  final VoidCallback? onSkip;

  final Widget Function(BuildContext context, VoidCallback pause) builder;

  @override
  State<GamePauseScope> createState() => _GamePauseScopeState();
}

class _GamePauseScopeState extends State<GamePauseScope> {
  bool _open = false;

  void _pause() => unawaited(_runPause());

  Future<void> _runPause() async {
    final bloc = context.read<LevelBloc>();
    if (_open || bloc.state.isWon) return;
    _open = true;
    widget.onPausedChanged?.call(true);
    final PauseChoice choice;
    try {
      choice = await showPauseSheet(context, skip: widget.skipOffer?.call());
    } finally {
      _open = false;
      if (mounted) widget.onPausedChanged?.call(false);
    }
    if (!mounted || bloc.isClosed) return;
    switch (choice) {
      case PauseChoice.resume:
        break;
      case PauseChoice.restart:
        bloc.add(const RestartPressed());
      case PauseChoice.menu:
        widget.onMenu();
      case PauseChoice.skip:
        widget.onSkip?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocSelector<LevelBloc, LevelPlayState, bool>(
      selector: (s) => s.isWon,
      builder: (context, won) => PopScope(
        canPop: won,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _pause();
        },
        child: widget.builder(context, _pause),
      ),
    );
  }
}
