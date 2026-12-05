import 'package:equatable/equatable.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';

/// What a daily mission asks for. [id] is stored in saves: never rename.
enum MissionKind {
  winLevels('win_levels'),
  threeStars('three_stars'),
  noHelpers('no_helpers'),
  serveOrders('serve_orders');

  MissionKind(this.id);

  final String id;

  static MissionKind? byId(String? id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}

/// One of today's missions and how far along it is.
class Mission extends Equatable {
  const Mission({
    required this.kind,
    required this.target,
    this.progress = 0,
    this.claimed = false,
  });

  static Mission? fromJson(Object? json) {
    if (json is! Map) return null;
    final kind = MissionKind.byId(json['kind'] as String?);
    if (kind == null) return null;
    return Mission(
      kind: kind,
      target: json['target'] as int? ?? 1,
      progress: json['progress'] as int? ?? 0,
      claimed: json['claimed'] as bool? ?? false,
    );
  }

  final MissionKind kind;
  final int target;
  final int progress;
  final bool claimed;

  bool get done => progress >= target;
  bool get claimable => done && !claimed;

  Mission advance(int by) =>
      copyWith(progress: (progress + by).clamp(0, target));

  Mission copyWith({int? progress, bool? claimed}) => Mission(
    kind: kind,
    target: target,
    progress: progress ?? this.progress,
    claimed: claimed ?? this.claimed,
  );

  Map<String, Object?> toJson() => {
    'kind': kind.id,
    'target': target,
    'progress': progress,
    'claimed': claimed,
  };

  @override
  List<Object?> get props => [kind, target, progress, claimed];
}

/// Daily missions, the win streak and chests, saved as one blob.
class EngagementSave extends Equatable {
  const EngagementSave({
    this.missionDay = 0,
    this.missions = const [],
    this.winStreak = 0,
    this.bestStreak = 0,
    this.lastChestMs = 0,
    this.milestonesClaimed = 0,
    this.zenSolved = 0,
    this.skipDay = 0,
    this.skipsThatDay = 0,
    this.achievements = const {},
    this.lastSeenDay = 0,
    this.returnGiftPending = false,
    this.ordersServed = 0,
    this.missionsDone = 0,
  });

  factory EngagementSave.fromJson(Map<String, Object?> json) => EngagementSave(
    missionDay: json['missionDay'] as int? ?? 0,
    missions: [
      for (final m in (json['missions'] as List?) ?? const [])
        ?Mission.fromJson(m),
    ],
    winStreak: json['winStreak'] as int? ?? 0,
    bestStreak: json['bestStreak'] as int? ?? 0,
    lastChestMs: json['lastChestMs'] as int? ?? 0,
    milestonesClaimed: json['milestonesClaimed'] as int? ?? 0,
    zenSolved: json['zenSolved'] as int? ?? 0,
    skipDay: json['skipDay'] as int? ?? 0,
    skipsThatDay: json['skipsThatDay'] as int? ?? 0,
    achievements: {
      for (final a in (json['achievements'] as List?) ?? const [])
        if (a is String) a,
    },
    lastSeenDay: json['lastSeenDay'] as int? ?? 0,
    returnGiftPending: json['returnGiftPending'] as bool? ?? false,
    ordersServed: json['ordersServed'] as int? ?? 0,
    missionsDone: json['missionsDone'] as int? ?? 0,
  );

  static const spec = BlobSpec(key: 'engagement', version: 1);

  /// yyyymmdd the [missions] belong to.
  final int missionDay;
  final List<Mission> missions;

  /// Levels won in a row without a restart.
  final int winStreak;
  final int bestStreak;

  /// When the free chest was last opened (ms since epoch).
  final int lastChestMs;

  /// Milestone chests opened; one comes every 10 levels cleared.
  final int milestonesClaimed;

  /// Zen levels solved; picks the next Zen level. Added without a version
  /// bump: older saves have 0.
  final int zenSolved;

  /// yyyymmdd of the last skipped level and how many were skipped that
  /// day (skips are capped per day).
  final int skipDay;
  final int skipsThatDay;

  /// Achievement ids already claimed.
  final Set<String> achievements;

  /// yyyymmdd the app was last opened, and whether a welcome-back gift
  /// waits (after a week or more away).
  final int lastSeenDay;
  final bool returnGiftPending;

  /// Lifetime counts for achievements.
  final int ordersServed;
  final int missionsDone;

  EngagementSave copyWith({
    int? missionDay,
    List<Mission>? missions,
    int? winStreak,
    int? bestStreak,
    int? lastChestMs,
    int? milestonesClaimed,
    int? zenSolved,
    int? skipDay,
    int? skipsThatDay,
    Set<String>? achievements,
    int? lastSeenDay,
    bool? returnGiftPending,
    int? ordersServed,
    int? missionsDone,
  }) => EngagementSave(
    missionDay: missionDay ?? this.missionDay,
    missions: missions ?? this.missions,
    winStreak: winStreak ?? this.winStreak,
    bestStreak: bestStreak ?? this.bestStreak,
    lastChestMs: lastChestMs ?? this.lastChestMs,
    milestonesClaimed: milestonesClaimed ?? this.milestonesClaimed,
    zenSolved: zenSolved ?? this.zenSolved,
    skipDay: skipDay ?? this.skipDay,
    skipsThatDay: skipsThatDay ?? this.skipsThatDay,
    achievements: achievements ?? this.achievements,
    lastSeenDay: lastSeenDay ?? this.lastSeenDay,
    returnGiftPending: returnGiftPending ?? this.returnGiftPending,
    ordersServed: ordersServed ?? this.ordersServed,
    missionsDone: missionsDone ?? this.missionsDone,
  );

  Map<String, Object?> toJson() => {
    'missionDay': missionDay,
    'missions': [for (final m in missions) m.toJson()],
    'winStreak': winStreak,
    'bestStreak': bestStreak,
    'lastChestMs': lastChestMs,
    'milestonesClaimed': milestonesClaimed,
    'zenSolved': zenSolved,
    'skipDay': skipDay,
    'skipsThatDay': skipsThatDay,
    'achievements': achievements.toList()..sort(),
    'lastSeenDay': lastSeenDay,
    'returnGiftPending': returnGiftPending,
    'ordersServed': ordersServed,
    'missionsDone': missionsDone,
  };

  @override
  List<Object?> get props => [
    missionDay,
    missions,
    winStreak,
    bestStreak,
    lastChestMs,
    milestonesClaimed,
    zenSolved,
    skipDay,
    skipsThatDay,
    achievements,
    lastSeenDay,
    returnGiftPending,
    ordersServed,
    missionsDone,
  ];
}
