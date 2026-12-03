import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tint_tangle/core/constants/palette.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';

/// Level grid: completed levels show stars, the next is open, rest locked.
class LevelSelectPage extends StatelessWidget {
  const LevelSelectPage({super.key});

  static const shownLevels = 300;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Levels'),
        backgroundColor: Colors.transparent,
        leading: BackButton(onPressed: () => context.go('/')),
      ),
      body: BlocBuilder<ProgressCubit, ProgressState>(
        builder: (context, progress) {
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: shownLevels,
            itemBuilder: (context, i) {
              final level = i + 1;
              return _LevelTile(
                level: level,
                stars: progress.stars[level] ?? 0,
                unlocked: progress.isUnlocked(level),
                current: level == progress.nextLevel,
              );
            },
          );
        },
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.current,
  });

  final int level;
  final int stars;
  final bool unlocked;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final color = !unlocked
        ? Colors.white12
        : current
        ? TintPalette.uiGreen
        : TintPalette.uiPurple;
    return GestureDetector(
      onTap: unlocked ? () => context.go('/play/$level') : null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (unlocked)
              Text(
                '$level',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              )
            else
              const Icon(Icons.lock, size: 22, color: Colors.white38),
            if (stars > 0)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var s = 1; s <= 3; s++)
                    Icon(
                      Icons.star,
                      size: 12,
                      color: s <= stars ? TintPalette.gold : Colors.black26,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
