import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// x2 coins for a rewarded ad, shown only while it can still pay.
class DoubleCoinsButton extends StatelessWidget {
  const DoubleCoinsButton({
    required this.reward,
    required this.doubled,
    required this.onDouble,
    super.key,
  });

  final ValueListenable<int> reward;
  final ValueListenable<bool> doubled;
  final GamePressCallback onDouble;

  @override
  Widget build(BuildContext context) {
    final ads = context.read<AdsService>();
    return ListenableBuilder(
      // Rebuild when the x2 is used, coins arrive or an ad finishes loading.
      listenable: Listenable.merge([doubled, reward, ads.readiness]),
      builder: (context, _) {
        final ready =
            !doubled.value &&
            reward.value > 0 &&
            ads.isReady(AdPlacement.doubleReward);
        if (!ready) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: GameButton(
            label: context.l10n.winDouble,
            variant: GameButtonVariant.gold,
            adBadge: true,
            width: 240,
            onPressed: onDouble,
          ),
        );
      },
    );
  }
}
