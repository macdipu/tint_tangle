import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Toast when the hint solver finds no winning move.
  ///
  /// In en, this message translates to:
  /// **'No winning pour from here. Try Undo or Restart.'**
  String get gameNoHint;

  /// Toast offering a rewarded ad when the player cannot afford a helper.
  ///
  /// In en, this message translates to:
  /// **'Not enough coins. Watch an ad instead?'**
  String get gameShortWatchAd;

  /// No description provided for @gameShortOfCoins.
  ///
  /// In en, this message translates to:
  /// **'Not enough coins'**
  String get gameShortOfCoins;

  /// Toast action that opens a rewarded ad.
  ///
  /// In en, this message translates to:
  /// **'Watch ad'**
  String get gameWatchAd;

  /// No description provided for @gameCanBuy.
  ///
  /// In en, this message translates to:
  /// **'You can now buy {item} in the Store'**
  String gameCanBuy(String item);

  /// No description provided for @gameStreakBonus.
  ///
  /// In en, this message translates to:
  /// **'Win streak! +{coins} coins'**
  String gameStreakBonus(int coins);

  /// No description provided for @gamePotionsOne.
  ///
  /// In en, this message translates to:
  /// **'+1 potion for the shop'**
  String get gamePotionsOne;

  /// No description provided for @gamePotionsMany.
  ///
  /// In en, this message translates to:
  /// **'+{count} potions for the shop'**
  String gamePotionsMany(int count);

  /// No description provided for @attemptResumed.
  ///
  /// In en, this message translates to:
  /// **'Picked up where you left off'**
  String get attemptResumed;

  /// No description provided for @restart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menu;

  /// No description provided for @keepPlaying.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get keepPlaying;

  /// No description provided for @hudDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get hudDaily;

  /// No description provided for @hudZen.
  ///
  /// In en, this message translates to:
  /// **'Zen'**
  String get hudZen;

  /// No description provided for @hudLevel.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String hudLevel(int level);

  /// No description provided for @hudMovesPar.
  ///
  /// In en, this message translates to:
  /// **'Moves {moves}  ·  Par {par}'**
  String hudMovesPar(int moves, int par);

  /// Screen reader text for the moves counter.
  ///
  /// In en, this message translates to:
  /// **'{moves} moves, par {par}'**
  String hudMovesParSemantics(int moves, int par);

  /// No description provided for @loadingTip1.
  ///
  /// In en, this message translates to:
  /// **'Pour onto the same colour'**
  String get loadingTip1;

  /// No description provided for @loadingTip2.
  ///
  /// In en, this message translates to:
  /// **'An empty bottle takes any colour'**
  String get loadingTip2;

  /// No description provided for @loadingTip3.
  ///
  /// In en, this message translates to:
  /// **'Fewer pours earn more stars'**
  String get loadingTip3;

  /// No description provided for @loadingTip4.
  ///
  /// In en, this message translates to:
  /// **'Stuck? An extra bottle opens the way'**
  String get loadingTip4;

  /// No description provided for @loadingTip5.
  ///
  /// In en, this message translates to:
  /// **'Plan a few pours ahead'**
  String get loadingTip5;

  /// No description provided for @loadingDaily.
  ///
  /// In en, this message translates to:
  /// **'Brewing the daily'**
  String get loadingDaily;

  /// No description provided for @loadingZen.
  ///
  /// In en, this message translates to:
  /// **'Brewing something calm'**
  String get loadingZen;

  /// No description provided for @loadingLevel.
  ///
  /// In en, this message translates to:
  /// **'Brewing level'**
  String get loadingLevel;

  /// No description provided for @loadErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Oops!'**
  String get loadErrorTitle;

  /// No description provided for @loadErrorBody.
  ///
  /// In en, this message translates to:
  /// **'This potion would not brew.'**
  String get loadErrorBody;

  /// No description provided for @tipHint.
  ///
  /// In en, this message translates to:
  /// **'Stuck? A hint shows one good pour'**
  String get tipHint;

  /// No description provided for @tipBottle.
  ///
  /// In en, this message translates to:
  /// **'An extra empty bottle gives you room'**
  String get tipBottle;

  /// No description provided for @tipHidden.
  ///
  /// In en, this message translates to:
  /// **'Dark layers are hidden. Pour off what is above to see them'**
  String get tipHidden;

  /// No description provided for @tipSmall.
  ///
  /// In en, this message translates to:
  /// **'The corked bottle holds one layer less'**
  String get tipSmall;

  /// No description provided for @tipLock.
  ///
  /// In en, this message translates to:
  /// **'Locked! Fill a bottle with the lock color to open it'**
  String get tipLock;

  /// No description provided for @helperUndoPack.
  ///
  /// In en, this message translates to:
  /// **'Five more undos'**
  String get helperUndoPack;

  /// No description provided for @helperExtraBottle.
  ///
  /// In en, this message translates to:
  /// **'Extra bottle'**
  String get helperExtraBottle;

  /// No description provided for @helperHint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get helperHint;

  /// No description provided for @milestoneReached.
  ///
  /// In en, this message translates to:
  /// **'Milestone reached: level {level}!'**
  String milestoneReached(int level);

  /// No description provided for @milestoneLeft.
  ///
  /// In en, this message translates to:
  /// **'{left} more to level {level}'**
  String milestoneLeft(int left, int level);

  /// No description provided for @milestoneProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress to level {level}'**
  String milestoneProgress(int level);

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @pauseTitle.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pauseTitle;

  /// No description provided for @pauseRestartTitle.
  ///
  /// In en, this message translates to:
  /// **'Restart?'**
  String get pauseRestartTitle;

  /// No description provided for @pauseRestartBody.
  ///
  /// In en, this message translates to:
  /// **'Start this level again? Your pours so far are lost.'**
  String get pauseRestartBody;

  /// No description provided for @pauseSkipTitle.
  ///
  /// In en, this message translates to:
  /// **'Skip level?'**
  String get pauseSkipTitle;

  /// No description provided for @pauseSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip level'**
  String get pauseSkip;

  /// No description provided for @pauseSkipConfirm.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get pauseSkipConfirm;

  /// No description provided for @pauseSkipBody.
  ///
  /// In en, this message translates to:
  /// **'The level counts as cleared with no stars. You can come back for stars any time. {left, plural, =1{1 skip left today.} other{{left} skips left today.}}'**
  String pauseSkipBody(int left);

  /// No description provided for @pauseSound.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get pauseSound;

  /// No description provided for @pauseMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get pauseMusic;

  /// No description provided for @stuckTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of moves?'**
  String get stuckTitle;

  /// No description provided for @stuckBody.
  ///
  /// In en, this message translates to:
  /// **'No pour left. Pick a way out:'**
  String get stuckBody;

  /// No description provided for @circlingTitle.
  ///
  /// In en, this message translates to:
  /// **'Going in circles?'**
  String get circlingTitle;

  /// No description provided for @circlingBody.
  ///
  /// In en, this message translates to:
  /// **'Same spots again. Try another way:'**
  String get circlingBody;

  /// No description provided for @keepTrying.
  ///
  /// In en, this message translates to:
  /// **'Keep trying'**
  String get keepTrying;

  /// No description provided for @stuckAddBottle.
  ///
  /// In en, this message translates to:
  /// **'+1 Bottle'**
  String get stuckAddBottle;

  /// No description provided for @winDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily complete!'**
  String get winDaily;

  /// No description provided for @winZen.
  ///
  /// In en, this message translates to:
  /// **'Calm and sorted'**
  String get winZen;

  /// No description provided for @winLevel.
  ///
  /// In en, this message translates to:
  /// **'Level complete!'**
  String get winLevel;

  /// No description provided for @winDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get winDone;

  /// No description provided for @winNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get winNext;

  /// No description provided for @winDouble.
  ///
  /// In en, this message translates to:
  /// **'x2 coins'**
  String get winDouble;

  /// No description provided for @winStarsSemantics.
  ///
  /// In en, this message translates to:
  /// **'{stars} of 3 stars'**
  String winStarsSemantics(int stars);

  /// No description provided for @helperWatchAd.
  ///
  /// In en, this message translates to:
  /// **'watch an ad'**
  String get helperWatchAd;

  /// No description provided for @helperPrice.
  ///
  /// In en, this message translates to:
  /// **'{price} coins'**
  String helperPrice(int price);

  /// No description provided for @helperPriceShort.
  ///
  /// In en, this message translates to:
  /// **'{price} coins, not enough'**
  String helperPriceShort(int price);

  /// Screen reader summary of the board.
  ///
  /// In en, this message translates to:
  /// **'Game board: {bottles} bottles, {finished} finished. Tap a bottle to pick it up, then tap where to pour.'**
  String boardSemantics(int bottles, int finished);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
