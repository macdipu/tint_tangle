import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Opt-in for daily reminders (PLAY_POLICY_HOOKS_COIN_ECONOMY: ask after
/// level 10 with a reason, never at first launch).
abstract final class ReminderAsk {
  /// TipsRepository id: the reason popup shows once per install.
  static const tip = 'reminder_ask';

  /// Levels cleared before the popup may show.
  static const afterLevel = 10;

  /// Turns reminders on if the system allows it. Asks for the Android 13+
  /// permission first; on older Android it is granted already. Returns
  /// whether reminders are now on. Nothing is given for saying yes.
  static Future<bool> enable(
    SettingsCubit settings,
    ReminderService service,
  ) async {
    final allowed = await service.requestPermission();
    await settings.setReminders(on: allowed);
    return allowed;
  }

  /// The reason popup. True when the player tapped "Remind me".
  static Future<bool> show(BuildContext context) async {
    final yes = await showGamePopup<bool>(
      context,
      title: 'Daily reminders?',
      child: Builder(
        builder: (popup) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'One gentle note a day, at most: when your daily gift or '
              'Grand Brew is ready, or your streak needs you. Turn it off '
              'any time in Settings.',
              textAlign: TextAlign.center,
              style: GameTextStyles.body,
            ),
            const SizedBox(height: 16),
            GameButton(
              label: 'Remind me',
              onPressed: () => Navigator.of(popup).pop(true),
            ),
            const SizedBox(height: 8),
            GameButton(
              label: 'Not now',
              variant: GameButtonVariant.secondary,
              onPressed: () => Navigator.of(popup).pop(false),
            ),
          ],
        ),
      ),
    );
    return yes ?? false;
  }
}
