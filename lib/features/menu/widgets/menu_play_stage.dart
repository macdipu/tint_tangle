import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/menu/widgets/menu_bob.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// The lab-scene centrepiece: a big bobbing Play button floating over the
/// brass pedestal, with the level it opens on a ribbon in front.
///
/// Laid out at one design width and scaled down as a whole on narrow
/// phones, so the ribbon (fixed height) never outgrows the pedestal.
class MenuPlayStage extends StatelessWidget {
  const MenuPlayStage({super.key});

  static const _pedestal = 'assets/images/bottles/pedestal.png';
  static const double _width = 300;

  /// The generated pedestal art is 300 x 140.
  static const double _pedestalHeight = _width * 140 / 300;

  @override
  Widget build(BuildContext context) {
    final next = context.select<ProgressCubit, int>((c) => c.state.nextLevel);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: _width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MenuBob(
              child: GameButton(
                label: 'Play',
                icon: 'icon_play',
                width: _width * 0.9,
                semanticLabel: next > LevelPlan.lastLevel
                    ? 'All levels done'
                    : 'Play level $next',
                onPressed: () => context.go(
                  next > LevelPlan.lastLevel ? '/more-soon' : '/play/$next',
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: _width,
              height: _pedestalHeight,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.topCenter,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      _pedestal,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                  // Hung over the pedestal's front, like a lab label.
                  Positioned(
                    top: _pedestalHeight * 0.18,
                    child: Ribbon('Level $next'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
