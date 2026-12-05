import 'package:flutter_test/flutter_test.dart';
import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/features/daily/daily_rules.dart';
import 'package:tint_tangle/features/economy/coin_rules.dart';
import 'package:tint_tangle/features/economy/economy_config.dart';
import 'package:tint_tangle/features/engagement/achievement.dart';
import 'package:tint_tangle/features/engagement/engagement_rules.dart';
import 'package:tint_tangle/features/potion_shop/potion_shop_rules.dart';

/// How a simulated player behaves. Rates are per level, so 0.2 hints means
/// one hint every 5 levels.
class _Player {
  const _Player({
    required this.name,
    required this.watchesAds,
    this.levelsPerDay = 10,
  });

  final String name;
  final bool watchesAds;
  final int levelsPerDay;

  double hintsPerLevel(int level) => level < 40
      ? 0
      : level < 100
      ? 0.2
      : 0.35;

  double bottlesPerLevel(int level) => level < 80 ? 0 : 0.1;

  int stars(int level) => LevelCurve.slotFor(level) == LevelSlot.boss ? 2 : 3;
}

/// Coins after each level, playing 1..300 in order.
Map<int, int> _simulate(_Player p) {
  var coins = CoinRules.starterCoins.toDouble();
  final balance = <int, int>{};
  final calendarAvg =
      DailyRules.calendarRewards.reduce((a, b) => a + b) /
      DailyRules.calendarRewards.length;
  final missionAvg =
      EngagementRules.missionCoins.values.reduce((a, b) => a + b) /
      EngagementRules.missionCoins.length;
  // An order of 3 potions with an average 20% tip; about 2 served a day
  // (the shop holds 3 and restocks every 4 h).
  const orderAvg =
      (PotionShopRules.coinsPerOrder + PotionShopRules.coinsPerPotion * 3) *
      1.2;

  for (var level = 1; level <= 300; level++) {
    final reward = CoinRules.levelReward(
      level,
      p.stars(level),
      previousStars: 0,
    );
    coins += reward;
    // The optional x2 on every other win for an ad watcher.
    if (p.watchesAds && level.isEven) coins += reward;
    coins -= p.hintsPerLevel(level) * CoinRules.hintPrice;
    coins -= p.bottlesPerLevel(level) * CoinRules.extraBottlePrice;
    // Achievements: the level ones at their level, the rest by L100.
    for (final a in Achievement.values) {
      final at = switch (a) {
        Achievement.levels50 ||
        Achievement.levels150 ||
        Achievement.levels300 => a.target,
        _ => 100,
      };
      if (level == at) coins += a.coins;
    }
    if (level % EngagementRules.milestoneLevels == 0) {
      coins += EngagementRules.milestoneCoins;
    }

    // Once a day, after the day's last level.
    if (level % p.levelsPerDay == 0) {
      if (level >= DailyRules.calendarUnlockLevel) coins += calendarAvg;
      if (level >= DailyRules.challengeUnlockLevel) {
        coins += DailyRules.challengeReward;
      }
      coins += EngagementRules.missionsPerDay * missionAvg;
      // Most players open the free chest about twice a day.
      coins += 2 * EngagementRules.chestCoins;
      coins += 2 * orderAvg;
      coins += PotionShopRules.giftCoins(level ~/ p.levelsPerDay);
      if (p.watchesAds) {
        coins += DailyRules.bonusAdsPerDay * DailyRules.bonusAdCoins;
      }
    }
    balance[level] = coins.round();
  }
  return balance;
}

/// Debug aid: the balances at a few levels for both players.
void printBalances() {
  const players = [
    _Player(name: 'no ads', watchesAds: false),
    _Player(name: 'ad watcher', watchesAds: true),
  ];
  for (final p in players) {
    final b = _simulate(p);
    // A debug aid run by hand, so printing is the point.
    // ignore: avoid_print
    print(
      '${p.name}: '
      '${[
        for (final l in [20, 50, 100, 200, 300]) 'L$l=${b[l]}',
      ]}',
    );
  }
}

void main() {
  const noAds = _Player(name: 'no ads', watchesAds: false);
  const ads = _Player(name: 'ad watcher', watchesAds: true);

  setUp(() => EconomyConfig.current = const EconomyConfig());

  test('a player who never watches an ad never runs dry', () {
    final b = _simulate(noAds);
    for (final e in b.entries) {
      expect(e.value, greaterThan(0), reason: '${noAds.name} at L${e.key}');
    }
    // Pinned near today's tuning (L50 ~3.4k, L300 ~15k): a careless number
    // change moves these and fails the build. Retune on purpose, then here.
    expect(b[50], inInclusiveRange(2000, 5000));
    expect(b[300], inInclusiveRange(9000, 21000));
  });

  test('a casual player (5 levels a day) never runs dry either', () {
    const casual = _Player(name: 'casual', watchesAds: false, levelsPerDay: 5);
    for (final e in _simulate(casual).entries) {
      expect(e.value, greaterThan(0), reason: 'casual at L${e.key}');
    }
  });

  test('ads help, but do not make coins pointless', () {
    final with_ = _simulate(ads);
    final without = _simulate(noAds);
    expect(with_[300]! > without[300]!, isTrue);
    expect(with_[300]! < without[300]! * 3, isTrue);
  });

  test('rewarded coins alone cannot keep Calm Day running', () {
    expect(
      DailyRules.bonusAdsPerDay * DailyRules.bonusAdCoins,
      lessThan(CoinRules.calmDayPrice ~/ 2),
    );
  });

  test('late helpers stay a real decision', () {
    final lateWin = CoinRules.levelReward(299, 3, previousStars: 0);
    expect(CoinRules.hintPrice, greaterThan(lateWin * 2));
    expect(CoinRules.extraBottlePrice, greaterThan(lateWin * 4));
  });
}
