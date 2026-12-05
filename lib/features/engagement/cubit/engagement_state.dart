import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/engagement/engagement_rules.dart';
import 'package:tint_tangle/features/engagement/engagement_save.dart';

class EngagementState extends Equatable {
  const EngagementState({
    this.save = const EngagementSave(),
    this.nowMs = 0,
    this.cleared = 0,
    this.loaded = false,
  });

  final EngagementSave save;

  /// Wall clock at the last load, for the free chest.
  final int nowMs;

  /// Levels cleared at the last load, for milestone chests.
  final int cleared;
  final bool loaded;

  List<Mission> get missions => save.missions;
  bool get chestReady =>
      loaded && EngagementRules.chestReady(save.lastChestMs, nowMs);
  int get milestonesReady =>
      EngagementRules.milestonesReady(cleared, save.milestonesClaimed);

  /// Rewards waiting to be taken, for the menu badge.
  int get waiting =>
      missions.where((m) => m.claimable).length +
      (chestReady ? 1 : 0) +
      milestonesReady;

  @override
  List<Object?> get props => [save, nowMs, cleared, loaded];
}
