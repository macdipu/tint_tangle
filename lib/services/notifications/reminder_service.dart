import 'package:equatable/equatable.dart';

/// One local notification to show at [at] (device local time).
class Reminder extends Equatable {
  const Reminder({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  /// Stable per slot, so a new plan replaces the old one cleanly.
  final int id;
  final DateTime at;
  final String title;
  final String body;

  @override
  List<Object?> get props => [id, at, title, body];
}

/// Opt-in daily reminders (RETENTION_HABIT_REVENUE 4.4). Plain game
/// reminders only: never ads, never rewards for allowing them.
abstract interface class ReminderService {
  Future<void> init();

  /// Whether the system lets the app post notifications right now.
  Future<bool> enabled();

  /// Shows the system permission dialog (Android 13+). True when allowed.
  Future<bool> requestPermission();

  /// Cancels every pending reminder and schedules [reminders] instead.
  Future<void> replaceAll(List<Reminder> reminders);

  Future<void> cancelAll();
}

/// Platforms without reminders.
class NoReminderService implements ReminderService {
  const NoReminderService();

  @override
  Future<void> init() async {}

  @override
  Future<bool> enabled() async => false;

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> replaceAll(List<Reminder> reminders) async {}

  @override
  Future<void> cancelAll() async {}
}

/// In-memory service for tests.
class FakeReminderService implements ReminderService {
  FakeReminderService({this.allowed = true});

  /// What the permission dialog answers.
  bool allowed;
  bool permissionAsked = false;
  List<Reminder> scheduled = const [];

  @override
  Future<void> init() async {}

  @override
  Future<bool> enabled() async => allowed && permissionAsked;

  @override
  Future<bool> requestPermission() async {
    permissionAsked = true;
    return allowed;
  }

  @override
  Future<void> replaceAll(List<Reminder> reminders) async =>
      scheduled = List.unmodifiable(reminders);

  @override
  Future<void> cancelAll() async => scheduled = const [];
}
