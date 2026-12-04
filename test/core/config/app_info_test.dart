import 'package:flutter_test/flutter_test.dart';
import 'package:tint_tangle/core/config/app_info.dart';

void main() {
  AppInfo withUrl(String url) =>
      AppInfo(version: '1.0.0', buildNumber: '1', privacyPolicyUrl: url);

  test('version label includes the build number when known', () {
    expect(withUrl('').versionLabel, 'Version 1.0.0 (1)');
    expect(
      const AppInfo(version: '2.0.0', buildNumber: '').versionLabel,
      'Version 2.0.0',
    );
    expect(AppInfo.unknown.versionLabel, isEmpty);
  });

  test('privacy policy accepts only web addresses', () {
    expect(
      withUrl(' https://example.com/p ').privacyPolicy,
      Uri.parse('https://example.com/p'),
    );
    expect(withUrl('').privacyPolicy, isNull);
    expect(withUrl('example.com/p').privacyPolicy, isNull);
    expect(withUrl('javascript:alert(1)').privacyPolicy, isNull);
    expect(withUrl('https://').privacyPolicy, isNull);
  });
}
