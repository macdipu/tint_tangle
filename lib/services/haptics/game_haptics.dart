import 'package:tint_tangle/services/haptics/haptics_service.dart';

/// Haptics for board events, each checked against the Vibration setting at
/// the moment it fires, so the Settings switch applies at once.
class GameHaptics {
  const GameHaptics(this._service, this._on);

  /// Never vibrates.
  static const off = GameHaptics(NoHapticsService(), _never);

  static bool _never() => false;

  final HapticsService _service;
  final bool Function() _on;

  void select() {
    if (_on()) _service.selection();
  }

  void pour() {
    if (_on()) _service.light();
  }

  void bottleDone() {
    if (_on()) _service.medium();
  }

  void invalid() {
    if (_on()) _service.medium();
  }

  void win() {
    if (_on()) _service.heavy();
  }

  void star() {
    if (_on()) _service.light();
  }
}
