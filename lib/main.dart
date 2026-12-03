import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Temporary entry point until M3 (bootstrap + app + game).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Portrait only, upright (matches AndroidManifest and iOS Info.plist).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const _Placeholder());
}

class _Placeholder extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('Tint Tangle'))),
    );
  }
}
