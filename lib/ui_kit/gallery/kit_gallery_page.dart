import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Debug-only screen that shows every kit widget, so the kit can be checked
/// on a device without visiting each game screen (M9a G1 exit criteria).
class KitGalleryPage extends StatefulWidget {
  const KitGalleryPage({super.key});

  @override
  State<KitGalleryPage> createState() => _KitGalleryPageState();
}

class _KitGalleryPageState extends State<KitGalleryPage> {
  static const _tabs = ['Jars', 'Backgrounds', 'Shelves', 'Liquids', 'Corks'];

  final GlobalKey _burstFrom = GlobalKey();
  var _coins = 1240;
  final _stars = 87;
  var _tab = 0;
  var _sound = true;
  var _music = false;
  var _progress = 0.35;

  void _burst() {
    final box = _burstFrom.currentContext!.findRenderObject()! as RenderBox;
    final from = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _coins += 50);
    unawaited(
      RewardBurst.show(context, kind: RewardKind.coin, amount: 50, from: from),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: GameColors.background,
      child: SafeArea(
        child: DefaultTextStyle(
          style: GameTextStyles.body,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('UI kit', style: GameTextStyles.title),
              _section('Counters', [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    CoinCounter(value: _coins),
                    StarCounter(value: _stars),
                    const StreakFlame(days: 6),
                  ],
                ),
              ]),
              _section('Buttons', [
                GameButton(
                  key: _burstFrom,
                  label: 'Collect',
                  onPressed: _burst,
                ),
                GameButton(
                  label: 'Hint',
                  variant: GameButtonVariant.gold,
                  price: 60,
                  onPressed: () => setState(() => _coins -= 60),
                ),
                GameButton(
                  label: 'x2 coins',
                  variant: GameButtonVariant.info,
                  adBadge: true,
                  onPressed: () {},
                ),
                GameButton(
                  label: 'Restart',
                  variant: GameButtonVariant.danger,
                  onPressed: () {},
                ),
                const GameButton(label: 'Disabled', onPressed: null),
                Wrap(
                  spacing: 12,
                  children: [
                    RoundIconButton(icon: 'icon_undo', onPressed: () {}),
                    RoundIconButton(
                      icon: 'icon_hint',
                      base: 'round_gold',
                      badge: '3',
                      onPressed: () {},
                    ),
                    RoundIconButton(
                      icon: 'icon_settings',
                      base: 'round_blue',
                      onPressed: () {},
                    ),
                  ],
                ),
              ]),
              _section('Tags', [
                const Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    GameBadge(text: 'NEW'),
                    AdBadge(),
                    PriceTag(amount: 1500),
                    PriceTag(amount: 3000, canAfford: false),
                  ],
                ),
                const SizedBox(
                  width: 160,
                  height: 100,
                  child: LockOverlay(
                    reason: 'Level 20',
                    child: ColoredBox(color: GameColors.primary),
                  ),
                ),
              ]),
              _section('Controls', [
                GameTabs(
                  labels: _tabs,
                  selectedIndex: _tab,
                  onSelected: (i) => setState(() => _tab = i),
                ),
                GameToggleRow(
                  label: 'Sound',
                  value: _sound,
                  onChanged: (v) => setState(() => _sound = v),
                ),
                GameToggleRow(
                  label: 'Music',
                  value: _music,
                  onChanged: (v) => setState(() => _music = v),
                ),
                ProgressTube(
                  value: _progress,
                  label: '${(_progress * 20).round()}/20',
                ),
                GameButton(
                  label: 'Fill tube',
                  variant: GameButtonVariant.secondary,
                  onPressed: () => setState(
                    () => _progress = _progress >= 1 ? 0 : _progress + 0.25,
                  ),
                ),
              ]),
              _section('Surfaces', [
                const GamePanel(
                  title: 'Wood panel',
                  style: GamePanelStyle.wood,
                  child: SizedBox(height: 60),
                ),
                const GamePanel(
                  title: 'Brass panel',
                  child: SizedBox(height: 60),
                ),
                GameButton(
                  label: 'Popup',
                  variant: GameButtonVariant.secondary,
                  onPressed: () => showGamePopup<void>(
                    context,
                    title: 'Level complete!',
                    child: const Text(
                      'Three stars!',
                      style: GameTextStyles.body,
                    ),
                  ),
                ),
                GameButton(
                  label: 'Sheet',
                  variant: GameButtonVariant.secondary,
                  onPressed: () => showGameSheet<void>(
                    context,
                    title: 'Out of moves?',
                    child: const SizedBox(height: 120),
                  ),
                ),
                GameButton(
                  label: 'Toast',
                  variant: GameButtonVariant.secondary,
                  onPressed: () => GameToast.show(
                    context,
                    message: 'Watch an ad for an extra bottle',
                    icon: GameToastIcon.ad,
                    actionLabel: 'Watch ad',
                    onAction: () {},
                  ),
                ),
              ]),
              _section('Loader', [
                const GameLoader(tip: 'Pour onto the same colour'),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GameTextStyles.heading),
        for (final c in children)
          Padding(padding: const EdgeInsets.only(top: 12), child: c),
      ],
    ),
  );
}
