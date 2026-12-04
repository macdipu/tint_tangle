import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/reminders/reminder_planner.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';

/// Schedules reminders when the player leaves and clears them when they
/// come back, so nothing fires while the game is open and every plan
/// starts from the latest visit (see [ReminderPlanner]).
class ReminderHost extends StatefulWidget {
  const ReminderHost({
    required this.child,
    this.clock = DateTime.now,
    super.key,
  });

  final Widget child;
  final DateTime Function() clock;

  @override
  State<ReminderHost> createState() => _ReminderHostState();
}

class _ReminderHostState extends State<ReminderHost> {
  late final AppLifecycleListener _listener;
  late final ReminderService _service = context.read<ReminderService>();
  late final StreamSubscription<SettingsState> _settings;

  // Lifecycle calls can overlap (hide, then show at once); each waits for
  // the one before so the last word wins.
  Future<void> _queue = Future.value();

  void _run(Future<void> Function() job) {
    _queue = _queue.then((_) => job()).catchError((Object _) {});
  }

  @override
  void initState() {
    super.initState();
    _run(_service.cancelAll);
    _listener = AppLifecycleListener(
      onHide: () => _run(_schedule),
      onShow: () => _run(_service.cancelAll),
    );
    _settings = context.read<SettingsCubit>().stream.listen((s) {
      if (!s.remindersOn) _run(_service.cancelAll);
    });
  }

  Future<void> _schedule() async {
    if (!mounted) return;
    final on = context.read<SettingsCubit>().state.remindersOn;
    final daily = context.read<DailyCubit>().state;
    final cleared = context.read<ProgressCubit>().state.nextLevel - 1;
    // Permission can be withdrawn in system settings at any time.
    if (!on || daily.todayKey == 0 || !await _service.enabled()) {
      await _service.cancelAll();
      return;
    }
    await _service.replaceAll(
      ReminderPlanner.plan(
        now: widget.clock(),
        daily: daily,
        clearedLevels: cleared,
      ),
    );
  }

  @override
  void dispose() {
    _listener.dispose();
    unawaited(_settings.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
