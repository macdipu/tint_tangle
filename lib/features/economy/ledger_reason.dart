/// Reason codes for coin changes (ADR-0003, D6). Stored in saves: never
/// rename one.
abstract final class LedgerReason {
  static const levelWin = 'level_win';
  static const starBonus = 'star_bonus';
  static const doubleReward = 'double_reward';
  static const dailyChallenge = 'daily_challenge';
  static const dailyCalendar = 'daily_calendar';
  static const rewardedAd = 'rewarded_ad';
  static const hint = 'hint';
  static const extraBottle = 'extra_bottle';
  static const refund = 'refund';
  static const buyItem = 'buy_item';
  static const buyBundle = 'buy_bundle';
  static const calmHour = 'calm_hour';
  static const calmDay = 'calm_day';
  static const skipLevel = 'skip_level';
  static const undoPack = 'undo_pack';
  static const buyHelper = 'buy_helper';
  static const potionOrder = 'potion_order';
  static const orderRefresh = 'order_refresh';
  static const doubleOrder = 'double_order';
  static const familiarGift = 'familiar_gift';
  static const familiarTreat = 'familiar_treat';
  static const mission = 'mission';
  static const chest = 'chest';
  static const winStreak = 'win_streak';
  static const zen = 'zen';
  static const achievement = 'achievement';
  static const returnGift = 'return_gift';
  static const other = 'other';
}
