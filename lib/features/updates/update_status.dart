import 'package:flutter/foundation.dart';
import 'package:tint_tangle/services/updates/update_service.dart';

/// What the app knows about a newer version on Play, for every screen that
/// shows it (the launch popup, the Settings row, the menu badge), and the
/// one place that starts the download and the restart.
///
/// Not a Listenable itself (providers refuse those); listen to [changes].
class UpdateStatus {
  UpdateStatus(this._service);

  final ValueNotifier<int> _version = ValueNotifier(0);

  /// Fires whenever anything here changes.
  Listenable get changes => _version;

  void _notify() => _version.value++;

  void dispose() => _version.dispose();

  final UpdateService _service;
  UpdateCheck _check = UpdateCheck.none;
  bool _ready = false;
  bool _downloading = false;

  /// A newer version is on Play (or already downloaded).
  bool get available => _check.available || _ready;

  /// Downloaded; a restart installs it.
  bool get ready => _ready;
  bool get downloading => _downloading;

  void update(UpdateCheck check) {
    _check = check;
    if (check.downloaded) _ready = true;
    _notify();
  }

  /// Downloads the new version in the background. True once it is ready.
  Future<bool> download() async {
    if (_ready) return true;
    if (_downloading) return false;
    _downloading = true;
    _notify();
    try {
      return _ready = await _service.downloadFlexible();
    } finally {
      _downloading = false;
      _notify();
    }
  }

  /// Restarts into the downloaded version.
  Future<void> install() => _service.install();
}
