import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/features/menu/widgets/menu_daily_cards.dart';
import 'package:tint_tangle/features/menu/widgets/menu_missions_card.dart';
import 'package:tint_tangle/features/menu/widgets/menu_play_stage.dart';
import 'package:tint_tangle/features/menu/widgets/menu_side_buttons.dart';
import 'package:tint_tangle/features/menu/widgets/menu_top_bar.dart';
import 'package:tint_tangle/features/menu/widgets/menu_zen_card.dart';
import 'package:tint_tangle/features/store/cubit/look_cubit.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Home: the alchemy lab. Gauges along the top, the Play button bobbing on
/// its pedestal in the middle, daily cards on the left and round buttons
/// (Store, Levels, Settings) on the right, over the equipped background.
class MenuPage extends StatelessWidget {
  const MenuPage({this.clock = DateTime.now, super.key});

  /// Wall clock for the daily countdowns; tests pass a fixed one.
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final background = context.select<LookCubit, String>(
      (c) => 'assets/images/${c.state.backgroundKey}',
    );
    return ColoredBox(
      color: GameColors.background,
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(background),
            fit: BoxFit.cover,
          ),
        ),
        // Not inside a Material, so the text style is set here once.
        child: DefaultTextStyle(
          style: GameTextStyles.body,
          child: SizedBox.expand(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  children: [
                    const Align(
                      alignment: Alignment.topLeft,
                      child: MenuTopBar(),
                    ),
                    const SizedBox(height: 20),
                    const _Title(),
                    Expanded(
                      child: Row(
                        children: [
                          SizedBox(
                            width: 88,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  MenuDailyCards(clock: clock),
                                  const SizedBox(height: 14),
                                  const MenuMissionsCard(),
                                  const MenuZenCard(),
                                ],
                              ),
                            ),
                          ),
                          const Expanded(child: Center(child: MenuPlayStage())),
                          const SizedBox(
                            width: 88,
                            child: Center(child: MenuSideButtons()),
                          ),
                        ],
                      ),
                    ),
                    if (kDebugMode)
                      GameButton(
                        label: 'UI kit',
                        variant: GameButtonVariant.info,
                        width: 150,
                        onPressed: () => context.go('/kit'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        'Tint Tangle',
        maxLines: 1,
        style: GameTextStyles.title.copyWith(fontSize: 46),
      ),
    );
  }
}
