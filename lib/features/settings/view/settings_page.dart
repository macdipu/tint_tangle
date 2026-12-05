import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/core/config/app_info.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/features/settings/widgets/privacy_choices_button.dart';
import 'package:tint_tangle/features/settings/widgets/privacy_policy_button.dart';
import 'package:tint_tangle/features/settings/widgets/reminder_toggle_row.dart';
import 'package:tint_tangle/features/settings/widgets/update_row.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Sound, vibration and motion toggles, the privacy policy link, the app
/// version and, where the law requires it, the ad privacy choices.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final version = context.read<AppInfo>().versionLabel;
    return GameScreen(
      title: 'Settings',
      onBack: () => context.go('/'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: GamePanel(
                child: BlocBuilder<SettingsCubit, SettingsState>(
                  builder: (context, settings) {
                    final cubit = context.read<SettingsCubit>();
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GameToggleRow(
                          label: 'Sound',
                          value: settings.soundOn,
                          onChanged: (on) => cubit.setSound(on: on),
                        ),
                        GameToggleRow(
                          label: 'Music',
                          value: settings.musicOn,
                          onChanged: (on) => cubit.setMusic(on: on),
                        ),
                        GameToggleRow(
                          label: 'Vibration (haptics)',
                          value: settings.vibrationOn,
                          onChanged: (on) => cubit.setVibration(on: on),
                        ),
                        GameToggleRow(
                          label: 'Reduce motion',
                          value: settings.reduceMotion,
                          onChanged: (on) => cubit.setReduceMotion(on: on),
                        ),
                        GameToggleRow(
                          label: 'Colour-blind symbols',
                          value: settings.colourBlind,
                          onChanged: (on) => cubit.setColourBlind(on: on),
                        ),
                        const UpdateRow(),
                        const ReminderToggleRow(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const PrivacyPolicyButton(),
          const PrivacyChoicesButton(),
          const SizedBox(height: 32),
          const Text(
            'Tint Tangle',
            textAlign: TextAlign.center,
            style: GameTextStyles.heading,
          ),
          if (version.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              version,
              textAlign: TextAlign.center,
              style: GameTextStyles.caption,
            ),
          ],
          const SizedBox(height: 4),
          const Text(
            'Coins have no real-world value.',
            textAlign: TextAlign.center,
            style: GameTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
