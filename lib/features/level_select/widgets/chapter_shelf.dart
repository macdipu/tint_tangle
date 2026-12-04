import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/level_select/widgets/chapter_layout.dart';
import 'package:tint_tangle/features/level_select/widgets/level_tile.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// One chapter of 20 levels: a wooden shelf with a ribbon title, a tube
/// filling with the chapter's stars, and four rows of flasks. Rows 2 and 4
/// end in a boss flask, so they are taller and the jars stand on a plank.
class ChapterShelf extends StatelessWidget {
  const ChapterShelf({
    required this.chapter,
    required this.levelCount,
    required this.progress,
    required this.layout,
    required this.onOpenLevel,
    super.key,
  });

  /// Zero-based chapter index.
  final int chapter;

  /// Total levels shown on the page; slots past it stay empty.
  final int levelCount;
  final ProgressState progress;
  final ChapterLayout layout;
  final ValueChanged<int> onOpenLevel;

  static const int _perChapter = ChapterLayout.levelsPerChapter;

  int get _firstLevel => chapter * _perChapter + 1;

  @override
  Widget build(BuildContext context) {
    final first = _firstLevel;
    var stars = 0;
    for (var l = first; l < first + _perChapter; l++) {
      stars += progress.stars[l] ?? 0;
    }
    const maxStars = _perChapter * 3;
    final number = chapter + 1;

    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: layout.panelWidth,
        child: GamePanel(
          title: 'Chapter $number',
          style: GamePanelStyle.wood,
          padding: const EdgeInsets.fromLTRB(
            ChapterLayout.contentPadding,
            ChapterLayout.contentPadding,
            ChapterLayout.contentPadding,
            ChapterLayout.contentBottomPadding,
          ),
          child: SizedBox(
            height: layout.contentHeight,
            child: Column(
              children: [
                ProgressTube(
                  value: stars / maxStars,
                  color: LevelTile.liquidFor(first),
                  label: '$stars/$maxStars',
                  semanticLabel: 'Chapter $number stars',
                  height: ChapterLayout.tubeHeight,
                ),
                const SizedBox(height: ChapterLayout.tubeGap),
                for (var row = 0; row < ChapterLayout.rowsPerChapter; row++)
                  ..._row(row),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _row(int row) {
    final height = layout.rowHeight(row);
    final start = _firstLevel + row * ChapterLayout.columns;
    return [
      SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var l = start; l < start + ChapterLayout.columns; l++)
              SizedBox(
                width: layout.cell,
                child: l > levelCount ? null : _tile(l),
              ),
          ],
        ),
      ),
      const _Plank(),
      const SizedBox(height: ChapterLayout.rowGap),
    ];
  }

  Widget _tile(int level) {
    final boss = ChapterLayout.isBoss(level);
    final completed = progress.stars.containsKey(level);
    return LevelTile(
      key: ValueKey('level-$level'),
      level: level,
      stars: progress.stars[level] ?? 0,
      completed: completed,
      unlocked: progress.isUnlocked(level),
      current: level == progress.nextLevel,
      boss: boss,
      size: Size(
        layout.cell,
        boss ? layout.bossRowHeight : layout.normalRowHeight,
      ),
      starHeight: layout.starHeight,
      onTap: onOpenLevel,
    );
  }
}

/// The shelf board the flasks stand on.
class _Plank extends StatelessWidget {
  const _Plank();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(3)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB07A48), Color(0xFF6E4220)],
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x66000000),
            offset: Offset(1, 2),
            blurRadius: 2,
          ),
        ],
      ),
      child: SizedBox(
        height: ChapterLayout.shelfHeight,
        width: double.infinity,
      ),
    );
  }
}
