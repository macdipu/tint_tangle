import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/data/persistence/blob_store.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';

/// Count and coin total of one ledger reason, kept for analytics and
/// simulation checks.
class LedgerStat extends Equatable {
  const LedgerStat({this.count = 0, this.total = 0});

  factory LedgerStat.fromJson(Object? json) => json is Map
      ? LedgerStat(
          count: json['count'] as int? ?? 0,
          total: json['total'] as int? ?? 0,
        )
      : const LedgerStat();

  final int count;
  final int total;

  LedgerStat add(int amount) =>
      LedgerStat(count: count + 1, total: total + amount);

  Map<String, Object?> toJson() => {'count': count, 'total': total};

  @override
  List<Object?> get props => [count, total];
}

/// The player's economy, saved as one versioned blob (ADR-0003, D8): coins,
/// owned catalog ids, the equipped id per slot, timed entitlements and
/// ledger stats. One blob means a purchase (debit + grant + equip) is one
/// write.
class EconomySave extends Equatable {
  const EconomySave({
    required this.coins,
    this.owned = const {},
    this.equipped = const {},
    this.entitlements = const {},
    this.stats = const {},
    this.items = const {},
  });

  /// A new player's save.
  factory EconomySave.fresh() => EconomySave(coins: CoinRules.starterCoins);

  factory EconomySave.fromJson(Map<String, Object?> json) => EconomySave(
    coins: json['coins'] as int? ?? CoinRules.starterCoins,
    owned: {...?(json['owned'] as List?)?.whereType<String>()},
    equipped: {
      for (final e
          in ((json['equipped'] as Map?) ?? const <String, Object?>{}).entries)
        if (e.value is String) e.key as String: e.value as String,
    },
    entitlements: {
      for (final e
          in ((json['entitlements'] as List?) ?? const <Object?>[])
              .whereType<Map<Object?, Object?>>())
        if (e['id'] is String && e['expiresAt'] is int)
          e['id']! as String: e['expiresAt']! as int,
    },
    stats: {
      for (final e
          in ((json['ledgerStats'] as Map?) ?? const <String, Object?>{})
              .entries)
        e.key as String: LedgerStat.fromJson(e.value),
    },
    items: {
      for (final e
          in ((json['items'] as Map?) ?? const <String, Object?>{}).entries)
        if (e.value is int && (e.value as int) > 0)
          e.key as String: e.value as int,
    },
  );

  static const spec = BlobSpec(
    key: 'economy',
    version: 1,
    importLegacy: importLegacy,
  );

  /// Builds a v1 blob from the keys used before blobs (coins_v1,
  /// owned_backgrounds, background, calm_until_ms). Old background ids get
  /// their catalog prefix. Null on a fresh install.
  static Map<String, Object?>? importLegacy(SharedPreferences prefs) {
    final coins = prefs.getInt('coins_v1');
    final owned = prefs.getStringList('owned_backgrounds');
    final background = prefs.getString('background');
    final calm = prefs.getInt('calm_until_ms');
    if (coins == null && owned == null && background == null && calm == null) {
      return null;
    }
    return EconomySave(
      coins: coins ?? CoinRules.starterCoins,
      owned: {for (final id in owned ?? const <String>[]) 'bg.$id'},
      equipped: {if (background != null) 'background': 'bg.$background'},
      entitlements: {noInterstitials: ?calm},
    ).toJson();
  }

  /// Entitlement id that pauses between-level interstitials.
  static const noInterstitials = 'no_interstitials';

  /// Entitlement id of a Calm Day (24 h without between-level ads).
  static const noInterstitialsDay = 'no_interstitials_day';

  final int coins;
  final Set<String> owned;
  final Map<String, String> equipped;

  /// Entitlement id to expiry (ms since epoch).
  final Map<String, int> entitlements;
  final Map<String, LedgerStat> stats;

  /// Helper inventory: HelperItem id to how many the player holds. Added
  /// without a version bump: older saves simply have none.
  final Map<String, int> items;

  EconomySave copyWith({
    int? coins,
    Set<String>? owned,
    Map<String, String>? equipped,
    Map<String, int>? entitlements,
    Map<String, LedgerStat>? stats,
    Map<String, int>? items,
  }) => EconomySave(
    coins: coins ?? this.coins,
    owned: owned ?? this.owned,
    equipped: equipped ?? this.equipped,
    entitlements: entitlements ?? this.entitlements,
    stats: stats ?? this.stats,
    items: items ?? this.items,
  );

  Map<String, Object?> toJson() => {
    'coins': coins,
    'owned': owned.toList()..sort(),
    'equipped': equipped,
    'entitlements': [
      for (final e in entitlements.entries) {'id': e.key, 'expiresAt': e.value},
    ],
    'ledgerStats': {for (final e in stats.entries) e.key: e.value.toJson()},
    'items': items,
  };

  @override
  List<Object?> get props => [
    coins,
    owned,
    equipped,
    entitlements,
    stats,
    items,
  ];
}
