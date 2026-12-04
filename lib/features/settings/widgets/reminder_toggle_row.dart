import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/data/repositories/tips_repository.dart';
import 'package:tint_tangle/features/reminders/reminder_ask.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Daily reminders switch. Turning it on asks for the system permission;
/// if the system says no, the switch stays off and a toast says where to
/// allow it.
class ReminderToggleRow extends StatelessWidget {
  const ReminderToggleRow({super.key});

  Future<void> _turnOn(BuildContext context) async {
    final tips = context.read<TipsRepository>();
    final settings = context.read<SettingsCubit>();
    final service = context.read<ReminderService>();
    // Chosen here, so the menu never asks again.
    unawaited(tips.markSeen(ReminderAsk.tip));
    if (await ReminderAsk.enable(settings, service)) return;
    if (!context.mounted) return;
    GameToast.show(
      context,
      message: 'Notifications are blocked. Allow them in your phone settings.',
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final on = context.select<SettingsCubit, bool>((c) => c.state.remindersOn);
    return GameToggleRow(
      label: 'Daily reminders',
      value: on,
      onChanged: (value) => value
          ? unawaited(_turnOn(context))
          : unawaited(context.read<SettingsCubit>().setReminders(on: false)),
    );
  }
}
