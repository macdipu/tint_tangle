import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Round buttons down the right side of the lab: Potion Shop, Store, Levels,
/// Settings.
class MenuSideButtons extends StatelessWidget {
  const MenuSideButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Captioned(
          caption: 'Potions',
          child: RoundIconButton(
            icon: 'icon_add_bottle',
            base: 'round_green',
            semanticLabel: 'Potion Shop',
            size: 60,
            onPressed: () => context.go('/potions'),
          ),
        ),
        const SizedBox(height: 14),
        _Captioned(
          caption: 'Store',
          child: RoundIconButton(
            icon: 'icon_coin',
            base: 'round_gold',
            semanticLabel: 'Store',
            size: 60,
            onPressed: () => context.go('/shop'),
          ),
        ),
        const SizedBox(height: 14),
        _Captioned(
          caption: 'Levels',
          child: RoundIconButton(
            icon: 'icon_star',
            base: 'round_blue',
            semanticLabel: 'Levels',
            size: 60,
            onPressed: () => context.go('/levels'),
          ),
        ),
        const SizedBox(height: 14),
        _Captioned(
          caption: 'Settings',
          child: RoundIconButton(
            icon: 'icon_settings',
            semanticLabel: 'Settings',
            size: 60,
            onPressed: () => context.go('/settings'),
          ),
        ),
      ],
    );
  }
}

/// A small outlined name under a round button, so icons never have to be
/// guessed.
class _Captioned extends StatelessWidget {
  const _Captioned({required this.caption, required this.child});

  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        const SizedBox(height: 2),
        ExcludeSemantics(
          child: Text(
            caption,
            style: GameTextStyles.badge.copyWith(fontSize: 13),
          ),
        ),
      ],
    );
  }
}
