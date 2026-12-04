import 'package:package_info_plus/package_info_plus.dart';

/// Build facts the settings screen shows: version and the privacy policy
/// link.
class AppInfo {
  const AppInfo({
    required this.version,
    required this.buildNumber,
    this.privacyPolicyUrl = '',
  });

  /// Used in tests and when the platform cannot say.
  static const unknown = AppInfo(version: '', buildNumber: '');

  /// Comes from config/*.json (PRIVACY_POLICY_URL). Empty until the owner
  /// hosts the policy; the settings link stays hidden until then.
  static const configuredPrivacyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
  );

  /// Reads the version from the platform. Never throws: launch must not
  /// fail over a settings caption.
  static Future<AppInfo> load() async {
    var version = '';
    var buildNumber = '';
    try {
      final info = await PackageInfo.fromPlatform();
      version = info.version;
      buildNumber = info.buildNumber;
    } on Object {
      // Keep the empty version; the settings screen hides the row.
    }
    return AppInfo(
      version: version,
      buildNumber: buildNumber,
      // A compile-time constant that is often empty, so the lint takes it
      // for the default value.
      // ignore: avoid_redundant_argument_values
      privacyPolicyUrl: configuredPrivacyUrl,
    );
  }

  final String version;
  final String buildNumber;
  final String privacyPolicyUrl;

  /// "Version 1.0.0 (1)", or empty when unknown.
  String get versionLabel {
    if (version.isEmpty) return '';
    return buildNumber.isEmpty
        ? 'Version $version'
        : 'Version $version ($buildNumber)';
  }

  /// The policy page, or null when none is configured or the URL is not a
  /// web address.
  Uri? get privacyPolicy {
    final uri = Uri.tryParse(privacyPolicyUrl.trim());
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      return null;
    }
    return uri.host.isEmpty ? null : uri;
  }
}
