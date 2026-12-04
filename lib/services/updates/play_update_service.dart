import 'package:in_app_update/in_app_update.dart';
import 'package:tint_tangle/services/updates/update_service.dart';

/// Play Core in-app updates (Android only).
class PlayUpdateService implements UpdateService {
  const PlayUpdateService();

  @override
  Future<UpdateCheck> check() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      return UpdateCheck(
        available:
            info.updateAvailability == UpdateAvailability.updateAvailable,
        downloaded: info.installStatus == InstallStatus.downloaded,
        priority: info.updatePriority,
        flexibleAllowed: info.flexibleUpdateAllowed,
        immediateAllowed: info.immediateUpdateAllowed,
      );
    } on Object {
      // Not installed from Play, no Play Store, or offline.
      return UpdateCheck.none;
    }
  }

  @override
  Future<bool> downloadFlexible() async {
    try {
      return await InAppUpdate.startFlexibleUpdate() == AppUpdateResult.success;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> install() async {
    try {
      await InAppUpdate.completeFlexibleUpdate();
    } on Object {
      // The next launch installs it anyway.
    }
  }

  @override
  Future<void> updateNow() async {
    try {
      await InAppUpdate.performImmediateUpdate();
    } on Object {
      // Declined or failed: the player keeps playing this version.
    }
  }
}
