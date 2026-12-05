import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/pause_button.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Top of the game screen: pause button, level ribbon with the move count,
/// and the coin counter that won coins fly into.
class GameHud extends StatelessWidget {
  const GameHud({required this.coinTarget, required this.onPause, super.key});

  /// Handed to the [CoinCounter] so the win panel can aim its coins here.
  final RewardTarget coinTarget;

  /// Opens the pause sheet.
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final coins = context.select<EconomyCubit, int>((c) => c.state);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PauseButton(onPressed: onPause),
          Expanded(
            child: BlocBuilder<LevelBloc, LevelPlayState>(
              buildWhen: (a, b) =>
                  a.levelNumber != b.levelNumber ||
                  a.moves != b.moves ||
                  a.par != b.par,
              builder: (context, s) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Ribbon(switch (s.levelNumber) {
                    0 => context.l10n.hudDaily,
                    ZenRules.level => context.l10n.hudZen,
                    final n => context.l10n.hudLevel(n),
                  }, minWidth: 150),
                  // Tucked into the ribbon's tail space, so the HUD stays
                  // clear of the board's top inset.
                  Transform.translate(
                    offset: const Offset(0, -12),
                    child: Semantics(
                      label: context.l10n.hudMovesParSemantics(s.moves, s.par),
                      excludeSemantics: true,
                      child: Text(
                        context.l10n.hudMovesPar(s.moves, s.par),
                        style: GameTextStyles.caption,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: CoinCounter(value: coins, target: coinTarget, iconSize: 28),
          ),
        ],
      ),
    );
  }
}
