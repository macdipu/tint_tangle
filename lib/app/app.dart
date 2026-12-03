import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/router/app_router.dart';
import 'package:tint_tangle/core/constants/palette.dart';

class TintTangleApp extends StatelessWidget {
  const TintTangleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Tint Tangle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: TintPalette.backgroundBottom,
        colorScheme: ColorScheme.fromSeed(
          seedColor: TintPalette.uiPurple,
          brightness: Brightness.dark,
        ),
      ),
      routerConfig: appRouter,
    );
  }
}
