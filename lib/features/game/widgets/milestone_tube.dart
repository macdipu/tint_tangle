import 'package:flutter/widgets.dart';
import 'package:tint_tangle/l10n/l10n.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Glass tube filling toward the end of the current block of
/// [blockSize] levels (levels 1-10, 11-20, ...), counting [levelNumber]
/// as done.
class MilestoneTube extends StatelessWidget {
  const MilestoneTube({required this.levelNumber, super.key});

  final int levelNumber;

  static const blockSize = 10;

  /// Levels of the current block done, 1..[blockSize].
  static int doneInBlock(int level) => (level - 1) % blockSize + 1;

  /// Last level of the block [level] belongs to.
  static int blockEnd(int level) =>
      (level - 1) ~/ blockSize * blockSize + blockSize;

  @override
  Widget build(BuildContext context) {
    final done = doneInBlock(levelNumber);
    final end = blockEnd(levelNumber);
    final left = blockSize - done;
    final caption = left == 0
        ? context.l10n.milestoneReached(end)
        : context.l10n.milestoneLeft(left, end);
    return SizedBox(
      width: 240,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(caption, style: GameTextStyles.caption),
          const SizedBox(height: 4),
          ProgressTube(
            value: done / blockSize,
            label: '$done/$blockSize',
            height: 26,
            semanticLabel: context.l10n.milestoneProgress(end),
          ),
        ],
      ),
    );
  }
}
