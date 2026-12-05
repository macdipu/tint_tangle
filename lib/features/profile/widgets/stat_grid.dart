import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/profile/widgets/stat_tile.dart';

/// Stat tiles in rows of [columns], each row as tall as its tallest tile.
class StatGrid extends StatelessWidget {
  const StatGrid({required this.tiles, this.columns = 2, super.key});

  final List<StatTile> tiles;
  final int columns;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var r = 0; r < tiles.length; r += columns)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: 8),
                    Expanded(
                      child: r + c < tiles.length
                          ? tiles[r + c]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
