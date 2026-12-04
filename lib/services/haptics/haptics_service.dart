import 'dart:async';

import 'package:flutter/services.dart';

/// Device vibration. Abstract so tests and desktop runs need no platform
/// channel.
abstract interface class HapticsService {
  /// The short tick every tap answers with (§14.2 rule 3).
  void light();
}

/// Real implementation on top of the platform haptics channel.
class SystemHapticsService implements HapticsService {
  const SystemHapticsService();

  @override
  void light() => unawaited(HapticFeedback.lightImpact());
}

/// Records calls instead of vibrating, for tests.
class FakeHapticsService implements HapticsService {
  int lightCount = 0;

  @override
  void light() => lightCount++;
}
