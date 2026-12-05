import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One-time tips about the helpers, each shown once per install as an info
/// toast: the hint the first time it is affordable during play (or used),
/// the extra bottle the first time it is offered (stuck or circling sheet)
/// or used; covered layers, locks and small bottles on the first level with
/// each. Never on the tutorial levels, never over the win panel.
class GameTips extends StatefulWidget {
  const GameTips({required this.child, super.key});

  static const hintTip = 'first_hint';
  static const bottleTip = 'first_bottle';
  static const hiddenTip = 'first_hidden';

  static const hintMessage = 'Stuck? A hint shows one good pour';
  static const bottleMessage = 'An extra empty bottle gives you room';
  static const hiddenMessage =
      'Dark layers are hidden. Pour off what is above to see them';
  static const lockTip = 'first_lock';
  static const smallTip = 'first_small';
  static const smallMessage = 'The corked bottle holds one layer less';
  static const lockMessage =
      'Locked! Fill a bottle with the lock color to open it';

  /// Levels 1-2 teach by hand pointer; tips would talk over it.
  static const tutorialLevels = {1, 2};

  final Widget child;

  @override
  State<GameTips> createState() => _GameTipsState();
}

class _GameTipsState extends State<GameTips> {
  /// A tip from this level is (or may still be) on screen.
  bool _showing = false;

  /// State seen last, to spot what changed.
  late LevelPlayState _last;

  @override
  void initState() {
    super.initState();
    _last = context.read<LevelBloc>().state;
    // The first board with a mechanic explains it before any pour. One tip
    // at a time, in this order: lock, covered layers, small bottle; a tip
    // already seen lets the next one through.
    final board = _last.board;
    final locked = board.hasLocks;
    final covered = board.bottles.any((b) => b.hidden > 0);
    final small = board.bottles.any((b) => b.capacity < defaultBottleCapacity);
    if (locked || covered || small) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (locked) _show(context, GameTips.lockTip, GameTips.lockMessage);
        if (covered && !_showing) {
          _show(context, GameTips.hiddenTip, GameTips.hiddenMessage);
        }
        if (small && !_showing) {
          _show(context, GameTips.smallTip, GameTips.smallMessage);
        }
      });
    }
  }

  static bool _bottleOffered(LevelPlayState a, LevelPlayState b) =>
      b.extraBottlesUsed > a.extraBottlesUsed ||
      (b.canAddBottle &&
          ((!a.circling && b.circling) ||
              (a.status != LevelStatus.stuck &&
                  b.status == LevelStatus.stuck)));

  static bool _hintMoment(LevelPlayState a, LevelPlayState b) =>
      b.hintsUsed > a.hintsUsed || b.moves > a.moves;

  void _onChange(BuildContext context, LevelPlayState a, LevelPlayState b) {
    if (!a.isWon && b.isWon) {
      // The win panel owns the screen.
      if (_showing) GameToast.hide(context);
      _showing = false;
      return;
    }
    if (b.isWon || GameTips.tutorialLevels.contains(b.levelNumber)) return;
    if (_bottleOffered(a, b)) {
      _show(context, GameTips.bottleTip, GameTips.bottleMessage);
    } else if (_hintMoment(a, b)) {
      final affordable =
          context.read<EconomyCubit>().state >= b.helperPrice(HelperKind.hint);
      if (b.hintsUsed > a.hintsUsed || affordable) {
        _show(context, GameTips.hintTip, GameTips.hintMessage);
      }
    }
  }

  void _show(BuildContext context, String id, String message) {
    final tips = context.read<TipsRepository>();
    if (tips.seen(id)) return;
    // Only count it as seen if a host actually showed it.
    if (GameToast.show(context, message: message)) {
      _showing = true;
      unawaited(tips.markSeen(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LevelBloc, LevelPlayState>(
      listener: (context, s) {
        final previous = _last;
        _last = s;
        _onChange(context, previous, s);
      },
      child: widget.child,
    );
  }
}
