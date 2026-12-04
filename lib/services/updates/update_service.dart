import 'package:equatable/equatable.dart';

/// What Play says about a newer version.
class UpdateCheck extends Equatable {
  const UpdateCheck({
    this.available = false,
    this.downloaded = false,
    this.priority = 0,
    this.flexibleAllowed = false,
    this.immediateAllowed = false,
  });

  static const none = UpdateCheck();

  /// A newer version is on Play.
  final bool available;

  /// A flexible update finished downloading and waits for a restart.
  final bool downloaded;

  /// 0-5, set per release in the Play Developer API (5 = critical fix).
  final int priority;
  final bool flexibleAllowed;
  final bool immediateAllowed;

  @override
  List<Object?> get props => [
    available,
    downloaded,
    priority,
    flexibleAllowed,
    immediateAllowed,
  ];
}

enum UpdateAction {
  none,

  /// Download in the background while the player keeps playing.
  flexible,

  /// Full-screen Play update; only for critical fixes.
  immediate,

  /// A download is ready: offer a restart.
  install,
}

/// Picks the least intrusive update flow. Pure so the choice is tested.
abstract final class UpdatePolicy {
  /// Priority at which an update blocks the game (a broken release).
  static const immediatePriority = 4;

  static UpdateAction decide(UpdateCheck c) {
    if (c.downloaded) return UpdateAction.install;
    if (!c.available) return UpdateAction.none;
    if (c.priority >= immediatePriority && c.immediateAllowed) {
      return UpdateAction.immediate;
    }
    if (c.flexibleAllowed) return UpdateAction.flexible;
    return UpdateAction.none;
  }
}

/// Play in-app updates. Every call fails quietly: builds not installed from
/// Play (debug, sideloaded) have no update info.
abstract interface class UpdateService {
  Future<UpdateCheck> check();

  /// Starts a flexible download. True once it is downloaded and ready.
  Future<bool> downloadFlexible();

  /// Installs a downloaded flexible update (restarts the app).
  Future<void> install();

  /// Runs the full-screen immediate update.
  Future<void> updateNow();
}

/// Platforms and builds without Play updates.
class NoUpdateService implements UpdateService {
  const NoUpdateService();

  @override
  Future<UpdateCheck> check() async => UpdateCheck.none;

  @override
  Future<bool> downloadFlexible() async => false;

  @override
  Future<void> install() async {}

  @override
  Future<void> updateNow() async {}
}

/// Scripted service for tests.
class FakeUpdateService implements UpdateService {
  FakeUpdateService({this.next = UpdateCheck.none, this.downloads = true});

  UpdateCheck next;
  bool downloads;
  int checks = 0;
  int flexibleStarts = 0;
  int installs = 0;
  int immediates = 0;

  @override
  Future<UpdateCheck> check() async {
    checks++;
    return next;
  }

  @override
  Future<bool> downloadFlexible() async {
    flexibleStarts++;
    return downloads;
  }

  @override
  Future<void> install() async => installs++;

  @override
  Future<void> updateNow() async => immediates++;
}
