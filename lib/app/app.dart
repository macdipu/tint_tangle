import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/app/router/app_router.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/data/repositories/progress_repository.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';

class TintTangleApp extends StatelessWidget {
  const TintTangleApp({
    required this.levels,
    required this.progress,
    super.key,
  });

  final LevelRepository levels;
  final ProgressRepository progress;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<LevelRepository>.value(
      value: levels,
      child: BlocProvider(
        create: (_) {
          final cubit = ProgressCubit(progress);
          unawaited(cubit.load());
          return cubit;
        },
        child: MaterialApp.router(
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
        ),
      ),
    );
  }
}
