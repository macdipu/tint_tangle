import 'dart:math' as math;
import 'dart:ui';

/// Where one bottle sits: the world position of its mouth and its scale.
class BottleSlot {
  const BottleSlot(this.mouth, this.scale);

  /// Center of the bottle mouth (the bottle's anchor point).
  final Offset mouth;

  /// Display scale of the 256 x 640 bottle design.
  final double scale;
}

/// Arranges bottles in 1 to 3 centered rows inside a board area.
abstract final class BoardLayout {
  /// Bottle plus pedestal footprint in design units.
  static const contentWidth = 300.0;
  static const contentHeight = 661.0;

  /// Distance from the top of the footprint to the bottle mouth.
  static const mouthInset = 13.0;

  /// Largest scale, so a few bottles do not become huge.
  static const maxScale = 0.6;

  static int rowCount(int bottles) {
    if (bottles <= 4) return 1;
    if (bottles <= 10) return 2;
    return 3;
  }

  /// Bottles per row; earlier rows take the remainder.
  static List<int> rowSizes(int bottles) {
    final rows = rowCount(bottles);
    final base = bottles ~/ rows;
    final extra = bottles % rows;
    return [for (var r = 0; r < rows; r++) base + (r < extra ? 1 : 0)];
  }

  static List<BottleSlot> compute({required Rect area, required int count}) {
    if (count <= 0) return const [];
    final sizes = rowSizes(count);
    final cols = sizes.reduce(math.max);
    final cellW = area.width / cols;
    final cellH = area.height / sizes.length;
    final scale = math.min(
      maxScale,
      math.min(cellW * 0.95 / contentWidth, cellH * 0.93 / contentHeight),
    );

    final slots = <BottleSlot>[];
    for (var r = 0; r < sizes.length; r++) {
      final rowWidth = sizes[r] * cellW;
      final startX = area.left + (area.width - rowWidth) / 2;
      final cellTop = area.top + r * cellH;
      final contentTop = cellTop + (cellH - contentHeight * scale) / 2;
      final mouthY = contentTop + mouthInset * scale;
      for (var c = 0; c < sizes[r]; c++) {
        slots.add(
          BottleSlot(Offset(startX + (c + 0.5) * cellW, mouthY), scale),
        );
      }
    }
    return slots;
  }
}
