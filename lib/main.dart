import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tint_tangle/app/app.dart';
import 'package:tint_tangle/data/repositories/cosmetics_repository.dart';
import 'package:tint_tangle/data/repositories/daily_repository.dart';
import 'package:tint_tangle/data/repositories/economy_repository.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only, upright (matches AndroidManifest and iOS Info.plist).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Crash reporting is wired in M6.
  };
  final prefs = await SharedPreferences.getInstance();
  runApp(
    TintTangleApp(
      levels: PackLevelRepository(),
      progress: PrefsProgressRepository(prefs),
      economy: PrefsEconomyRepository(prefs),
      daily: PrefsDailyRepository(prefs),
      cosmetics: PrefsCosmeticsRepository(prefs),
    ),
  );
}
