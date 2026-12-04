import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/data/repositories/settings_repository.dart';
import 'package:tint_tangle/features/daily/cubit/daily_cubit.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/reminders/reminder_host.dart';
import 'package:tint_tangle/features/reminders/reminder_planner.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/notifications/reminder_service.dart';

void main() {
  final now = DateTime(2026, 12, 4, 18);

  Future<FakeReminderService> pump(
    WidgetTester tester, {
    required bool on,
    bool allowed = true,
    SettingsCubit? settings,
  }) async {
    final service = FakeReminderService(allowed: allowed);
    // As if the player already said yes once.
    if (on) await service.requestPermission();
    final settingsRepo = FakeSettingsRepository()..remindersOn = on;
    final cubit = settings ?? SettingsCubit(settingsRepo);
    final daily = DailyCubit(FakeDailyRepository(), clock: () => now);
    await daily.load();
    final progress = ProgressCubit(FakeProgressRepository());
    await progress.load();
    addTearDown(() async {
      await cubit.close();
      await daily.close();
      await progress.close();
    });
    await tester.pumpWidget(
      RepositoryProvider<ReminderService>.value(
        value: service,
        child: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cubit),
            BlocProvider.value(value: daily),
            BlocProvider.value(value: progress),
          ],
          child: ReminderHost(clock: () => now, child: const SizedBox()),
        ),
      ),
    );
    await tester.pump();
    return service;
  }

  Future<void> leave(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
  }

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  }

  testWidgets('leaving schedules the plan, coming back clears it', (
    tester,
  ) async {
    final service = await pump(tester, on: true);
    expect(service.scheduled, isEmpty);

    await leave(tester);
    expect(service.scheduled, hasLength(ReminderPlanner.days.length));
    expect(service.scheduled.first.at, DateTime(2026, 12, 5, 18));

    await comeBack(tester);
    expect(service.scheduled, isEmpty);
  });

  testWidgets('nothing is scheduled while reminders are off', (tester) async {
    final service = await pump(tester, on: false);
    await leave(tester);
    expect(service.scheduled, isEmpty);
  });

  testWidgets('nothing is scheduled when the system blocks them', (
    tester,
  ) async {
    final service = await pump(tester, on: true, allowed: false);
    await leave(tester);
    expect(service.scheduled, isEmpty);
  });

  testWidgets('turning reminders off cancels pending ones', (tester) async {
    final settings = SettingsCubit(
      FakeSettingsRepository()..remindersOn = true,
    );
    final service = await pump(tester, on: true, settings: settings);
    await service.replaceAll([Reminder(id: 1, at: now, title: 't', body: 'b')]);
    await settings.setReminders(on: false);
    await tester.pump();
    expect(service.scheduled, isEmpty);
  });
}
