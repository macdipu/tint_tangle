import 'package:flutter/widgets.dart';
import 'package:tint_tangle/l10n/gen/app_localizations.dart';

export 'package:tint_tangle/l10n/gen/app_localizations.dart';

/// English strings, used when a widget is built without localization
/// delegates (most widget tests pump a bare app).
final AppLocalizations _english = lookupAppLocalizations(const Locale('en'));

extension AppLocalizationsX on BuildContext {
  /// The strings for this context's locale, or English.
  AppLocalizations get l10n => AppLocalizations.of(this) ?? _english;
}
