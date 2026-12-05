// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get gameNoHint => 'No winning pour from here. Try Undo or Restart.';

  @override
  String get gameShortWatchAd => 'Not enough coins. Watch an ad instead?';

  @override
  String get gameShortOfCoins => 'Not enough coins';

  @override
  String get gameWatchAd => 'Watch ad';

  @override
  String gameCanBuy(String item) {
    return 'You can now buy $item in the Store';
  }

  @override
  String gameStreakBonus(int coins) {
    return 'Win streak! +$coins coins';
  }

  @override
  String get gamePotionsOne => '+1 potion for the shop';

  @override
  String gamePotionsMany(int count) {
    return '+$count potions for the shop';
  }

  @override
  String get attemptResumed => 'Picked up where you left off';

  @override
  String get restart => 'Restart';

  @override
  String get undo => 'Undo';

  @override
  String get resume => 'Resume';

  @override
  String get menu => 'Menu';

  @override
  String get keepPlaying => 'Keep playing';

  @override
  String get hudDaily => 'Daily';

  @override
  String get hudZen => 'Zen';

  @override
  String hudLevel(int level) {
    return 'Level $level';
  }

  @override
  String hudMovesPar(int moves, int par) {
    return 'Moves $moves  ·  Par $par';
  }

  @override
  String hudMovesParSemantics(int moves, int par) {
    return '$moves moves, par $par';
  }

  @override
  String get loadingTip1 => 'Pour onto the same colour';

  @override
  String get loadingTip2 => 'An empty bottle takes any colour';

  @override
  String get loadingTip3 => 'Fewer pours earn more stars';

  @override
  String get loadingTip4 => 'Stuck? An extra bottle opens the way';

  @override
  String get loadingTip5 => 'Plan a few pours ahead';

  @override
  String get loadingDaily => 'Brewing the daily';

  @override
  String get loadingZen => 'Brewing something calm';

  @override
  String get loadingLevel => 'Brewing level';

  @override
  String get loadErrorTitle => 'Oops!';

  @override
  String get loadErrorBody => 'This potion would not brew.';

  @override
  String get tipHint => 'Stuck? A hint shows one good pour';

  @override
  String get tipBottle => 'An extra empty bottle gives you room';

  @override
  String get tipHidden =>
      'Dark layers are hidden. Pour off what is above to see them';

  @override
  String get tipSmall => 'The corked bottle holds one layer less';

  @override
  String get tipLock => 'Locked! Fill a bottle with the lock color to open it';

  @override
  String get helperUndoPack => 'Five more undos';

  @override
  String get helperExtraBottle => 'Extra bottle';

  @override
  String get helperHint => 'Hint';

  @override
  String milestoneReached(int level) {
    return 'Milestone reached: level $level!';
  }

  @override
  String milestoneLeft(int left, int level) {
    return '$left more to level $level';
  }

  @override
  String milestoneProgress(int level) {
    return 'Progress to level $level';
  }

  @override
  String get pause => 'Pause';

  @override
  String get pauseTitle => 'Paused';

  @override
  String get pauseRestartTitle => 'Restart?';

  @override
  String get pauseRestartBody =>
      'Start this level again? Your pours so far are lost.';

  @override
  String get pauseSkipTitle => 'Skip level?';

  @override
  String get pauseSkip => 'Skip level';

  @override
  String get pauseSkipConfirm => 'Skip';

  @override
  String pauseSkipBody(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left skips left today.',
      one: '1 skip left today.',
    );
    return 'The level counts as cleared with no stars. You can come back for stars any time. $_temp0';
  }

  @override
  String get pauseSound => 'Sound';

  @override
  String get pauseMusic => 'Music';

  @override
  String get stuckTitle => 'Out of moves?';

  @override
  String get stuckBody => 'No pour left. Pick a way out:';

  @override
  String get circlingTitle => 'Going in circles?';

  @override
  String get circlingBody => 'Same spots again. Try another way:';

  @override
  String get keepTrying => 'Keep trying';

  @override
  String get stuckAddBottle => '+1 Bottle';

  @override
  String get winDaily => 'Daily complete!';

  @override
  String get winZen => 'Calm and sorted';

  @override
  String get winLevel => 'Level complete!';

  @override
  String get winDone => 'Done';

  @override
  String get winNext => 'Next';

  @override
  String get winDouble => 'x2 coins';

  @override
  String winStarsSemantics(int stars) {
    return '$stars of 3 stars';
  }

  @override
  String get helperWatchAd => 'watch an ad';

  @override
  String helperPrice(int price) {
    return '$price coins';
  }

  @override
  String helperPriceShort(int price) {
    return '$price coins, not enough';
  }

  @override
  String boardSemantics(int bottles, int finished) {
    return 'Game board: $bottles bottles, $finished finished. Tap a bottle to pick it up, then tap where to pour.';
  }
}
