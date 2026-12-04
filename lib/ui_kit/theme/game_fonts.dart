import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The single bundled font family (ADR-0002 allows exactly one OFL font).
abstract final class GameFonts {
  /// Must match the `family` in pubspec.yaml.
  static const family = 'Fredoka';

  static const licenseAsset = 'assets/fonts/OFL.txt';

  /// The OFL requires its text to ship with the font, so it is added to the
  /// licences page next to the package licences Flutter collects itself.
  static void registerLicense() {
    LicenseRegistry.addLicense(() async* {
      final text = await rootBundle.loadString(licenseAsset);
      yield LicenseEntryWithLineBreaks(const [family], text);
    });
  }
}
