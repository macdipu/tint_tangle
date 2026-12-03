import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only, upright (matches AndroidManifest and iOS Info.plist).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Crash reporting is wired in M6.
  };
  runApp(const TintTangleApp());
}
