import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// What the player picked on the pause sheet. Closing it any other way
/// (back, tap above it) means resume.
enum PauseChoice { resume, restart, menu, skip }

/// A paid skip the pause sheet may offer: its price and skips left today.
typedef SkipOffer = ({int price, int left});

/// Opens the pause sheet. The sheet is a modal route, so the board under it
/// gets no taps while it is up. Restart is confirmed before it is returned.
Future<PauseChoice> showPauseSheet(
  BuildContext context, {
  SkipOffer? skip,
}) async {
  final choice = await showGameSheet<PauseChoice>(
    context,
    title: context.l10n.pauseTitle,
    closeLabel: context.l10n.resume,
    child: PauseSheet(skip: skip),
  );
  return choice ?? PauseChoice.resume;
}

/// Asks before throwing the attempt away. True when the player confirms.
Future<bool> confirmRestart(BuildContext context) async {
  final ok = await showGamePopup<bool>(
    context,
    title: context.l10n.pauseRestartTitle,
    child: const _RestartConfirm(),
  );
  return ok ?? false;
}

/// Body of the pause sheet: a big Resume, Restart, the sound and music
/// switches, and the way back to the menu.
class PauseSheet extends StatelessWidget {
  const PauseSheet({this.skip, super.key});

  /// Shown as a Skip level button when set (the level may be skipped and
  /// skips are left today).
  final SkipOffer? skip;

  Future<void> _skip(BuildContext context, SkipOffer offer) async {
    final navigator = Navigator.of(context);
    final ok = await showGamePopup<bool>(
      context,
      title: context.l10n.pauseSkipTitle,
      child: _SkipConfirm(offer: offer),
    );
    if (ok ?? false) navigator.pop(PauseChoice.skip);
  }

  Future<void> _restart(BuildContext context) async {
    final navigator = Navigator.of(context);
    if (await confirmRestart(context)) navigator.pop(PauseChoice.restart);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsCubit>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GameButton(
          label: context.l10n.resume,
          icon: 'icon_play',
          width: 300,
          onPressed: () => Navigator.of(context).pop(PauseChoice.resume),
        ),
        const SizedBox(height: 10),
        GameButton(
          label: context.l10n.restart,
          icon: 'icon_restart',
          variant: GameButtonVariant.info,
          width: 240,
          onPressed: () => _restart(context),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, s) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GameToggleRow(
                  label: context.l10n.pauseSound,
                  value: s.soundOn,
                  onChanged: (on) => settings.setSound(on: on),
                ),
                GameToggleRow(
                  label: context.l10n.pauseMusic,
                  value: s.musicOn,
                  onChanged: (on) => settings.setMusic(on: on),
                ),
              ],
            ),
          ),
        ),
        if (skip case final offer?) ...[
          const SizedBox(height: 8),
          GameButton(
            label: context.l10n.pauseSkip,
            variant: GameButtonVariant.gold,
            price: offer.price,
            width: 240,
            onPressed: () => _skip(context, offer),
          ),
        ],
        const SizedBox(height: 6),
        GameButton(
          label: context.l10n.menu,
          variant: GameButtonVariant.secondary,
          width: 240,
          onPressed: () => Navigator.of(context).pop(PauseChoice.menu),
        ),
      ],
    );
  }
}

class _SkipConfirm extends StatelessWidget {
  const _SkipConfirm({required this.offer});

  final SkipOffer offer;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.pauseSkipBody(offer.left),
          textAlign: TextAlign.center,
          style: GameTextStyles.body,
        ),
        const SizedBox(height: 14),
        GameButton(
          label: context.l10n.pauseSkipConfirm,
          variant: GameButtonVariant.gold,
          price: offer.price,
          width: 220,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        GameButton(
          label: context.l10n.keepPlaying,
          variant: GameButtonVariant.secondary,
          width: 220,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}

class _RestartConfirm extends StatelessWidget {
  const _RestartConfirm();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.pauseRestartBody,
          textAlign: TextAlign.center,
          style: GameTextStyles.body,
        ),
        const SizedBox(height: 14),
        GameButton(
          label: context.l10n.restart,
          icon: 'icon_restart',
          variant: GameButtonVariant.danger,
          width: 220,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        GameButton(
          label: context.l10n.keepPlaying,
          variant: GameButtonVariant.secondary,
          width: 220,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
