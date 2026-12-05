import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/potion_shop/cubit/potion_shop_cubit.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_save.dart';
import 'package:tint_tangle/features/potion_shop/widgets/familiar_painter.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// The familiar: a one-time pick, then the pet with its stage, its daily
/// gift and a treat that adds a hint to the gift.
class FamiliarCard extends StatelessWidget {
  const FamiliarCard({required this.state, required this.coins, super.key});

  final PotionShopState state;

  /// Current balance, so the treat price turns red before it is tapped.
  final int coins;

  @override
  Widget build(BuildContext context) {
    final kind = state.familiar.kind;
    return GamePanel(
      title: 'Familiar',
      child: kind == null ? const _Pick() : _Pet(state: state, coins: coins),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Pick a friend for the shop. It grows each day you play.',
          textAlign: TextAlign.center,
          style: GameTextStyles.body,
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          children: [
            for (final k in FamiliarKind.values)
              GamePressable(
                semanticLabel: 'Pick the ${k.title}',
                onPressed: () => context.read<PotionShopCubit>().choose(k),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: CustomPaint(
                        painter: FamiliarPainter(kind: k, stage: 1),
                      ),
                    ),
                    Text(k.title, style: GameTextStyles.caption),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Pet extends StatelessWidget {
  const _Pet({required this.state, required this.coins});

  final PotionShopState state;
  final int coins;

  Future<void> _gift(BuildContext context) async {
    final hint = state.fedToday;
    final paid = await context.read<PotionShopCubit>().claimGift();
    if (!context.mounted || paid == 0) return;
    GameToast.show(
      context,
      message: hint ? '+$paid coins and a hint' : '+$paid coins',
      icon: GameToastIcon.coin,
    );
  }

  Future<void> _feed(BuildContext context) async {
    final fed = await context.read<PotionShopCubit>().feed();
    if (!context.mounted) return;
    GameToast.show(
      context,
      message: fed ? 'Yum! The gift adds a hint today' : 'Not enough coins',
      icon: GameToastIcon.coin,
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = state.familiar;
    final stage = state.stage;
    final days = f.daysPlayed;
    final next = stage < PotionShopRules.stageDays.length
        ? PotionShopRules.stageDays[stage] - days
        : null;
    // Naps until a level is won today; never sad, never lost.
    final asleep = f.lastPlayKey < state.todayKey;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 120,
          height: 110,
          child: CustomPaint(
            painter: FamiliarPainter(
              kind: f.kind!,
              stage: stage,
              asleep: asleep,
            ),
          ),
        ),
        Text(
          '${PotionShopRules.stageNames[stage]} ${f.kind!.title}',
          style: GameTextStyles.heading.copyWith(fontSize: 18),
        ),
        Text(
          next == null
              ? '$days days together'
              : '$days days together, grows in $next more',
          style: GameTextStyles.caption,
        ),
        if (asleep)
          const Text(
            'Napping. Win a level to wake it.',
            style: GameTextStyles.caption,
          ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GameButton(
              label: state.giftReady
                  ? 'Gift +${PotionShopRules.giftCoins(days)}'
                  : 'Gift taken',
              variant: GameButtonVariant.gold,
              width: 140,
              onPressed: state.giftReady ? () => _gift(context) : null,
            ),
            const SizedBox(width: 8),
            GameButton(
              label: state.fedToday ? 'Fed' : 'Treat',
              variant: GameButtonVariant.secondary,
              price: state.canFeed ? PotionShopRules.treatPrice : null,
              canAfford: coins >= PotionShopRules.treatPrice,
              width: 140,
              semanticLabel: 'Give a treat',
              onPressed: state.canFeed ? () => _feed(context) : null,
            ),
          ],
        ),
      ],
    );
  }
}
