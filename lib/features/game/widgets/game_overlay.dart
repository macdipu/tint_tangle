import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/economy/cubit/economy_cubit.dart';
import 'package:tint_tangle/features/game/bloc/level_bloc.dart';
import 'package:tint_tangle/features/game/widgets/pop_in.dart';
import 'package:tint_tangle/features/game/widgets/slide_up.dart';
import 'package:tint_tangle/features/game/widgets/stuck_panel.dart';
import 'package:tint_tangle/features/game/widgets/win_panel.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Dims the board and shows the win panel (popping in) or the stuck sheet
/// (sliding up) when the level ends either way; nothing otherwise.
class GameOverlay extends StatelessWidget {
  const GameOverlay({
    required this.reward,
    required this.doubled,
    required this.coinTarget,
    required this.onDouble,
    required this.onNext,
    this.onStarStamp,
    super.key,
  });

  final ValueListenable<int> reward;
  final ValueListenable<bool> doubled;
  final RewardTarget coinTarget;
  final GamePressCallback onDouble;
  final VoidCallback onNext;
  final VoidCallback? onStarStamp;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LevelBloc, LevelPlayState>(
      buildWhen: (a, b) =>
          a.status != b.status ||
          a.stars != b.stars ||
          a.canUndo != b.canUndo ||
          a.canAddBottle != b.canAddBottle,
      builder: (context, s) {
        if (s.status != LevelStatus.won && s.status != LevelStatus.stuck) {
          return const SizedBox.shrink();
        }
        final Widget content;
        if (s.status == LevelStatus.won) {
          content = Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: PopIn(
                child: WinPanel(
                  levelNumber: s.levelNumber,
                  stars: s.stars,
                  reward: reward,
                  doubled: doubled,
                  coinTarget: coinTarget,
                  onDouble: onDouble,
                  onNext: onNext,
                  onStarStamp: onStarStamp,
                ),
              ),
            ),
          );
        } else {
          final bloc = context.read<LevelBloc>();
          final ads = context.read<AdsService>();
          content = Align(
            alignment: Alignment.bottomCenter,
            child: SlideUp(
              child: ListenableBuilder(
                listenable: ads.readiness,
                builder: (context, _) => StuckPanel(
                  canUndo: s.canUndo,
                  canAddBottle: s.canAddBottle,
                  coins: context.select<EconomyCubit, int>((c) => c.state),
                  adReady: ads.isReady(AdPlacement.freeHelper),
                  onUndo: () => bloc.add(const UndoPressed()),
                  onAddBottle: () => bloc.add(const ExtraBottlePressed()),
                  onRestart: () => bloc.add(const RestartPressed()),
                ),
              ),
            ),
          );
        }
        // The scrim is opaque to taps, so the board cannot be played under
        // the panel.
        return SizedBox.expand(
          child: ColoredBox(color: GameColors.scrim, child: content),
        );
      },
    );
  }
}
