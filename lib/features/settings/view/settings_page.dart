import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';

/// Sound and vibration toggles and, where the law requires it, the ad
/// privacy choices.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ads = context.read<AdsService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: () => context.go('/')),
      ),
      body: ListView(
        children: [
          BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, settings) => Column(
              children: [
                SwitchListTile(
                  title: const Text('Sound'),
                  value: settings.soundOn,
                  onChanged: (value) =>
                      context.read<SettingsCubit>().setSound(on: value),
                ),
                SwitchListTile(
                  title: const Text('Vibration'),
                  value: settings.vibrationOn,
                  onChanged: (value) =>
                      context.read<SettingsCubit>().setVibration(on: value),
                ),
              ],
            ),
          ),
          FutureBuilder<bool>(
            future: ads.privacyOptionsRequired(),
            builder: (context, snap) {
              if (snap.data != true) return const SizedBox.shrink();
              return ListTile(
                title: const Text('Ad privacy choices'),
                subtitle: const Text('Change your ads consent'),
                trailing: const Icon(Icons.chevron_right),
                onTap: ads.showPrivacyOptions,
              );
            },
          ),
          const ListTile(
            title: Text('Tint Tangle'),
            subtitle: Text('Coins have no real-world value.'),
          ),
        ],
      ),
    );
  }
}
