import 'package:url_launcher/url_launcher.dart';

/// Opens web pages outside the app (privacy policy). Abstract so tests need
/// no platform channel.
abstract interface class LinkService {
  /// Opens [uri] in the browser; false when nothing could open it.
  Future<bool> open(Uri uri);
}

/// Real implementation on top of url_launcher.
class UrlLauncherLinkService implements LinkService {
  const UrlLauncherLinkService();

  @override
  Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object {
      // A missing browser must not crash the settings screen.
      return false;
    }
  }
}

/// Records the links instead of opening them, for tests.
class FakeLinkService implements LinkService {
  FakeLinkService({this.succeeds = true});

  final bool succeeds;
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return succeeds;
  }
}
