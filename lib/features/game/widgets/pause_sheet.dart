import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// What the player picked on the pause sheet. Closing it any other way
/// (back, tap above it) means resume.
enum PauseChoice { resume, restart, menu }

/// Opens the pause sheet. The sheet is a modal route, so the board under it
/// gets no taps while it is up. Restart is confirmed before it is returned.
Future<PauseChoice> showPauseSheet(BuildContext context) async {
  final choice = await showGameSheet<PauseChoice>(
    context,
    title: 'Paused',
    closeLabel: 'Resume',
    child: const PauseSheet(),
  );
  return choice ?? PauseChoice.resume;
}

/// Asks before throwing the attempt away. True when the player confirms.
Future<bool> confirmRestart(BuildContext context) async {
  final ok = await showGamePopup<bool>(
    context,
    title: 'Restart?',
    child: const _RestartConfirm(),
  );
  return ok ?? false;
}

/// Body of the pause sheet: a big Resume, Restart, the sound and music
/// switches, and the way back to the menu.
class PauseSheet extends StatelessWidget {
  const PauseSheet({super.key});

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
          label: 'Resume',
          icon: 'icon_play',
          width: 300,
          onPressed: () => Navigator.of(context).pop(PauseChoice.resume),
        ),
        const SizedBox(height: 10),
        GameButton(
          label: 'Restart',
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
                  label: 'Sound',
                  value: s.soundOn,
                  onChanged: (on) => settings.setSound(on: on),
                ),
                GameToggleRow(
                  label: 'Music',
                  value: s.musicOn,
                  onChanged: (on) => settings.setMusic(on: on),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        GameButton(
          label: 'Menu',
          variant: GameButtonVariant.secondary,
          width: 240,
          onPressed: () => Navigator.of(context).pop(PauseChoice.menu),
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
        const Text(
          'Start this level again? Your pours so far are lost.',
          textAlign: TextAlign.center,
          style: GameTextStyles.body,
        ),
        const SizedBox(height: 14),
        GameButton(
          label: 'Restart',
          icon: 'icon_restart',
          variant: GameButtonVariant.danger,
          width: 220,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        GameButton(
          label: 'Keep playing',
          variant: GameButtonVariant.secondary,
          width: 220,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
