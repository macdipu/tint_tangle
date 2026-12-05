import 'dart:async';

import 'package:flutter/services.dart';

/// Device vibration. Abstract so tests and desktop runs need no platform
/// channel.
abstract interface class HapticsService {
  /// The short tick every tap answers with (§14.2 rule 3).
  void light();

  /// A bottle picked up: the lightest tick there is.
  void selection();

  /// Something worth noticing: a bottle finished, a move refused.
  void medium();

  /// The level is won.
  void heavy();
}

/// Real implementation on top of the platform haptics channel.
class SystemHapticsService implements HapticsService {
  const SystemHapticsService();

  @override
  void light() => unawaited(HapticFeedback.lightImpact());

  @override
  void selection() => unawaited(HapticFeedback.selectionClick());

  @override
  void medium() => unawaited(HapticFeedback.mediumImpact());

  @override
  void heavy() => unawaited(HapticFeedback.heavyImpact());
}

/// Does nothing; for games built without a device (tests, previews).
class NoHapticsService implements HapticsService {
  const NoHapticsService();

  @override
  void light() {}

  @override
  void selection() {}

  @override
  void medium() {}

  @override
  void heavy() {}
}

/// Records calls instead of vibrating, for tests.
class FakeHapticsService implements HapticsService {
  int lightCount = 0;
  int selectionCount = 0;
  int mediumCount = 0;
  int heavyCount = 0;

  @override
  void light() => lightCount++;

  @override
  void selection() => selectionCount++;

  @override
  void medium() => mediumCount++;

  @override
  void heavy() => heavyCount++;
}
