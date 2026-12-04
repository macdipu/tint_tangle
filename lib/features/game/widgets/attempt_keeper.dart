import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/attempt_repository.dart';
import 'package:tint_tangle/features/game/attempt/level_attempt.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Keeps the level in play saved, so it survives the app being closed in
/// the background or the player stepping out to the menu.
///
/// Saves when the app is hidden and when the level is left; forgets the
/// save once the level is won. When the bloc started from a save, says so
/// and offers a fresh start.
class AttemptKeeper extends StatefulWidget {
  const AttemptKeeper({required this.slot, required this.child, super.key});

  static const resumedMessage = 'Picked up where you left off';

  /// See [LevelAttempt.slotFor].
  final String slot;
  final Widget child;

  @override
  State<AttemptKeeper> createState() => _AttemptKeeperState();
}

class _AttemptKeeperState extends State<AttemptKeeper> {
  // Cached: dispose runs before the bloc closes but cannot use context.
  late final LevelBloc _bloc;
  late final AttemptRepository _repo;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<LevelBloc>();
    _repo = context.read<AttemptRepository>();
    _lifecycle = AppLifecycleListener(onHide: _persist);
    // A bloc that starts with pours made was restored from a save.
    if (LevelAttempt.capture(_bloc.state, slot: widget.slot) != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _announce());
    }
  }

  void _announce() {
    if (!mounted) return;
    GameToast.show(
      context,
      message: AttemptKeeper.resumedMessage,
      actionLabel: 'Restart',
      onAction: () {
        if (!_bloc.isClosed) _bloc.add(const RestartPressed());
      },
    );
  }

  void _persist() {
    final attempt = LevelAttempt.capture(_bloc.state, slot: widget.slot);
    unawaited(attempt == null ? _repo.clear(widget.slot) : _repo.save(attempt));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _persist();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LevelBloc, LevelPlayState>(
      listenWhen: (a, b) => !a.isWon && b.isWon,
      listener: (context, s) => _persist(),
      child: widget.child,
    );
  }
}
