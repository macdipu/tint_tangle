import 'package:equatable/equatable.dart';

/// The pet that lives in the shop. The player picks one once.
///
/// [id] is stored in saves: never rename one.
enum FamiliarKind {
  owl('owl', 'Owl'),
  cat('cat', 'Cat'),
  slime('slime', 'Slime'),
  fox('fox', 'Fox');

  FamiliarKind(this.id, this.title);

  final String id;
  final String title;

  static FamiliarKind? byId(String? id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}

/// The familiar's saved state. It grows with days played, never with hours,
/// and never shrinks: missing days only means it naps.
class FamiliarSave extends Equatable {
  const FamiliarSave({
    this.kind,
    this.daysPlayed = 0,
    this.lastPlayKey = 0,
    this.lastGiftKey = 0,
    this.lastTreatKey = 0,
  });

  factory FamiliarSave.fromJson(Object? json) {
    if (json is! Map) return const FamiliarSave();
    return FamiliarSave(
      kind: FamiliarKind.byId(json['kind'] as String?),
      daysPlayed: json['daysPlayed'] as int? ?? 0,
      lastPlayKey: json['lastPlayKey'] as int? ?? 0,
      lastGiftKey: json['lastGiftKey'] as int? ?? 0,
      lastTreatKey: json['lastTreatKey'] as int? ?? 0,
    );
  }

  /// Null until the player has picked one.
  final FamiliarKind? kind;

  /// Distinct days with at least one level won.
  final int daysPlayed;

  /// yyyymmdd keys of the last day played, gift taken and treat given.
  final int lastPlayKey;
  final int lastGiftKey;
  final int lastTreatKey;

  FamiliarSave copyWith({
    FamiliarKind? kind,
    int? daysPlayed,
    int? lastPlayKey,
    int? lastGiftKey,
    int? lastTreatKey,
  }) => FamiliarSave(
    kind: kind ?? this.kind,
    daysPlayed: daysPlayed ?? this.daysPlayed,
    lastPlayKey: lastPlayKey ?? this.lastPlayKey,
    lastGiftKey: lastGiftKey ?? this.lastGiftKey,
    lastTreatKey: lastTreatKey ?? this.lastTreatKey,
  );

  Map<String, Object?> toJson() => {
    'kind': kind?.id,
    'daysPlayed': daysPlayed,
    'lastPlayKey': lastPlayKey,
    'lastGiftKey': lastGiftKey,
    'lastTreatKey': lastTreatKey,
  };

  @override
  List<Object?> get props => [
    kind,
    daysPlayed,
    lastPlayKey,
    lastGiftKey,
    lastTreatKey,
  ];
}
