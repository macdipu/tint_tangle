import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/profile/profile_stats.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Stars won in one chapter out of its 60, with a crown once all are won.
class ChapterMasteryRow extends StatelessWidget {
  const ChapterMasteryRow({required this.chapter, super.key});

  final ChapterMastery chapter;

  @override
  Widget build(BuildContext context) {
    final c = chapter;
    final name = 'Levels ${c.firstLevel}-${c.lastLevel}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(name, style: GameTextStyles.body)),
            if (c.mastered)
              Text(
                'Mastered',
                style: GameTextStyles.badge.copyWith(color: GameColors.gold),
              ),
          ],
        ),
        const SizedBox(height: 4),
        ProgressTube(
          value: c.stars / c.maxStars,
          label: '${c.stars}/${c.maxStars}',
          color: c.mastered ? GameColors.gold : null,
          semanticLabel: '$name, ${c.stars} of ${c.maxStars} stars',
          height: 22,
          fillOnAppear: false,
        ),
      ],
    );
  }
}
