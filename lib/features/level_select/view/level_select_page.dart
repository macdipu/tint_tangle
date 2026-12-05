import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/data/repositories/level_repository.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/level_select/widgets/chapter_list.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Level select: chapters of 20 levels on lab shelves. Finished levels are
/// filled potions with stars, the next one glows, the rest are corked.
class LevelSelectPage extends StatelessWidget {
  const LevelSelectPage({this.onOpenLevel, this.onBack, super.key});

  static const int shownLevels = LevelPlan.lastLevel;

  /// Opens a level; defaults to the `/play/N` route.
  final ValueChanged<int>? onOpenLevel;

  /// Defaults to going back to the menu.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProgressCubit, ProgressState>(
      builder: (context, progress) {
        return GameScreen(
          title: 'Levels',
          onBack: onBack ?? () => context.go('/'),
          trailing: [StarCounter(value: progress.totalStars)],
          child: ChapterList(
            progress: progress,
            levelCount: shownLevels,
            onOpenLevel: onOpenLevel ?? (level) => context.go('/play/$level'),
          ),
        );
      },
    );
  }
}
