import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/game/widgets/bouncing.dart';
import 'package:tint_tangle/features/game/widgets/double_coins_button.dart';
import 'package:tint_tangle/features/game/widgets/milestone_tube.dart';
import 'package:tint_tangle/features/game/widgets/win_stars.dart';
import 'package:tint_tangle/features/zen/zen_rules.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// "Level complete!" panel: stars stamp in, then the won coins fly from the
/// panel into the HUD's coin counter; an optional x2 coins ad, the milestone
/// tube and a bouncing Next button.
///
/// Coin flight contract: the page [RewardTarget.hold]s every coin it grants
/// for this win (the level reward, then the x2 bonus) on [coinTarget] before
/// [reward] grows, and this panel releases exactly what [reward] adds up to,
/// as a [RewardBurst] once the stars have landed (or at once on dispose).
class WinPanel extends StatefulWidget {
  const WinPanel({
    required this.levelNumber,
    required this.stars,
    required this.reward,
    required this.doubled,
    required this.coinTarget,
    required this.onDouble,
    required this.onNext,
    this.onStarStamp,
    this.showMilestone = true,
    super.key,
  });

  /// 0 for the Daily Challenge.
  final int levelNumber;
  final int stars;

  /// Coins won (grows when the x2 ad pays).
  final ValueListenable<int> reward;
  final ValueListenable<bool> doubled;
  final RewardTarget coinTarget;
  final GamePressCallback onDouble;
  final VoidCallback onNext;

  /// Each earned star landing (play the star sound).
  final VoidCallback? onStarStamp;

  /// Off when replaying a cleared level: the bar counts from this level,
  /// so it would show progress the player already passed.
  final bool showMilestone;

  @override
  State<WinPanel> createState() => _WinPanelState();
}

class _WinPanelState extends State<WinPanel> {
  final GlobalKey _coinsKey = GlobalKey(debugLabel: 'win coins');

  /// Coins already sent to the counter.
  int _flown = 0;
  bool _starsDone = false;

  @override
  void initState() {
    super.initState();
    widget.reward.addListener(_onReward);
  }

  void _onReward() {
    if (_starsDone) _flyCoins();
  }

  void _onStarsDone() {
    _starsDone = true;
    _flyCoins();
  }

  void _flyCoins() {
    if (!mounted) return;
    final amount = widget.reward.value - _flown;
    if (amount <= 0) return;
    _flown += amount;
    final box = _coinsKey.currentContext?.findRenderObject();
    final from = box is RenderBox && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : Rect.fromCircle(
            center: MediaQuery.sizeOf(context).center(Offset.zero),
            radius: 0,
          );
    // The burst holds the amount itself (unless it skips the flight);
    // dropping the page's hold now leaves exactly one in place.
    unawaited(
      RewardBurst.show(
        context,
        kind: RewardKind.coin,
        amount: amount,
        from: from,
        target: widget.coinTarget,
      ),
    );
    widget.coinTarget.release(amount);
  }

  @override
  void dispose() {
    widget.reward.removeListener(_onReward);
    // Leaving before the coins flew: show them on the counter anyway.
    // Released after this frame: the counter cannot rebuild while the tree
    // is locked.
    final rest = widget.reward.value - _flown;
    final target = widget.coinTarget;
    if (rest > 0) scheduleMicrotask(() => target.release(rest));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daily = widget.levelNumber == 0;
    final zen = widget.levelNumber == ZenRules.level;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: GamePanel(
        title: daily
            ? context.l10n.winDaily
            : zen
            ? context.l10n.winZen
            : context.l10n.winLevel,
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WinStars(
              stars: widget.stars,
              onStamp: widget.onStarStamp,
              onDone: _onStarsDone,
            ),
            const SizedBox(height: 8),
            SizedBox(
              key: _coinsKey,
              height: 40,
              child: ValueListenableBuilder<int>(
                valueListenable: widget.reward,
                builder: (context, coins, _) => coins == 0
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset(PriceTag.coinAsset, width: 32),
                          const SizedBox(width: 8),
                          Text('+$coins', style: GameTextStyles.counter),
                        ],
                      ),
              ),
            ),
            if (!daily && !zen && widget.showMilestone) ...[
              const SizedBox(height: 8),
              MilestoneTube(levelNumber: widget.levelNumber),
            ],
            DoubleCoinsButton(
              reward: widget.reward,
              doubled: widget.doubled,
              onDouble: widget.onDouble,
            ),
            const SizedBox(height: 16),
            Bouncing(
              child: GameButton(
                label: daily ? context.l10n.winDone : context.l10n.winNext,
                icon: 'icon_play',
                width: 240,
                onPressed: widget.onNext,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
