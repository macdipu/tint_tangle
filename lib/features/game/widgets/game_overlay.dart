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
/// (sliding up) when the level ends either way, or the softer "Going in
/// circles?" sheet when the player is looping; nothing otherwise.
class GameOverlay extends StatelessWidget {
  const GameOverlay({
    required this.reward,
    required this.doubled,
    required this.coinTarget,
    required this.onDouble,
    required this.onNext,
    this.onStarStamp,
    this.showMilestone = true,
    super.key,
  });

  final ValueListenable<int> reward;
  final ValueListenable<bool> doubled;
  final RewardTarget coinTarget;
  final GamePressCallback onDouble;
  final VoidCallback onNext;
  final VoidCallback? onStarStamp;

  /// Show the milestone tube on the win panel (off for replays).
  final bool showMilestone;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LevelBloc, LevelPlayState>(
      buildWhen: (a, b) =>
          a.status != b.status ||
          a.stars != b.stars ||
          a.canUndo != b.canUndo ||
          a.canAddBottle != b.canAddBottle ||
          a.circling != b.circling,
      builder: (context, s) {
        final circling = s.circling && s.status == LevelStatus.idle;
        if (s.status != LevelStatus.won &&
            s.status != LevelStatus.stuck &&
            !circling) {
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
                  showMilestone: showMilestone,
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
                builder: (context, _) {
                  final coins = context.select<EconomyCubit, int>(
                    (c) => c.state,
                  );
                  final adReady = ads.isReady(AdPlacement.freeHelper);
                  void undo() => bloc.add(const UndoPressed());
                  void addBottle() => bloc.add(const ExtraBottlePressed());
                  void restart() => bloc.add(const RestartPressed());
                  return circling
                      ? StuckPanel.circling(
                          canUndo: s.canUndo,
                          canAddBottle: s.canAddBottle,
                          coins: coins,
                          adReady: adReady,
                          onUndo: undo,
                          onAddBottle: addBottle,
                          onRestart: restart,
                          onClose: () => bloc.add(const CirclingDismissed()),
                          bottlePrice: s.helperPrice(HelperKind.extraBottle),
                        )
                      : StuckPanel(
                          canUndo: s.canUndo,
                          canAddBottle: s.canAddBottle,
                          coins: coins,
                          adReady: adReady,
                          onUndo: undo,
                          onAddBottle: addBottle,
                          onRestart: restart,
                          bottlePrice: s.helperPrice(HelperKind.extraBottle),
                        );
                },
              ),
            ),
          );
        }
        // The scrim is opaque to taps, so the board cannot be played under
        // the panel.
        final scrim = ColoredBox(color: GameColors.scrim, child: content);
        if (s.status != LevelStatus.won) return SizedBox.expand(child: scrim);
        // Confetti falls over the win panel; it never takes taps.
        return Stack(
          fit: StackFit.expand,
          children: [scrim, const ConfettiBurst()],
        );
      },
    );
  }
}
