import 'dart:math' as math;

import 'package:tint_engine/tint_engine.dart';
import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Fixed sizes of one chapter shelf for a given list width.
///
/// Every chapter has the same height, so the list can use a fixed item
/// extent (cheap to scroll through 300 levels) and the page can work out
/// where any level sits without laying it out first (auto-scroll).
class ChapterLayout {
  ChapterLayout(double width)
    : this._(math.min(width - 2 * listPadding, maxPanelWidth));

  ChapterLayout._(this.panelWidth)
    : cell =
          (panelWidth - 2 * SurfaceArt.panelFrame - contentPadding * 2) /
          columns;

  static const levelsPerChapter = 20;
  static const columns = 5;
  static const int rowsPerChapter = levelsPerChapter ~/ columns;

  static const double listPadding = 8;

  /// Keeps tiles from turning into huge jars on tablets.
  static const double maxPanelWidth = 560;
  static const double contentPadding = 6;
  static const double contentBottomPadding = 10;
  static const double tubeHeight = 26;
  static const double tubeGap = 10;
  static const double shelfHeight = 6;
  static const double rowGap = 4;
  static const double chapterGap = 6;

  final double panelWidth;

  /// Width of one level column inside the shelf.
  final double cell;

  double get normalRowHeight => cell * 1.4;

  /// Rows that hold a boss are taller so the boss jar can stand bigger.
  double get bossRowHeight => cell * 1.8;

  /// Height of the star strip under every jar.
  double get starHeight => cell * 0.26;

  /// Rows 1 and 3 (levels 6-10 and 16-20) end with a boss level.
  static bool rowHasBoss(int row) => row.isOdd;

  double rowHeight(int row) =>
      rowHasBoss(row) ? bossRowHeight : normalRowHeight;

  double get contentHeight {
    var h = tubeHeight + tubeGap;
    for (var r = 0; r < rowsPerChapter; r++) {
      h += rowHeight(r) + shelfHeight + rowGap;
    }
    return h;
  }

  /// From the top of the item to the top of the content (ribbon, frame).
  static const double contentTop =
      GamePanel.ribbonOverlap +
      SurfaceArt.panelFrame +
      contentPadding +
      // GamePanel keeps content clear of the ribbon's lower half.
      (GamePanel.ribbonOverlap - 12);

  /// Height of one chapter in the list, gap included.
  double get extent =>
      contentTop +
      contentHeight +
      contentBottomPadding +
      SurfaceArt.panelFrame +
      chapterGap;

  /// Vertical centre of [level]'s row, measured from its chapter's top.
  double rowCenterInChapter(int level) {
    final row = ((level - 1) % levelsPerChapter) ~/ columns;
    var y = contentTop + tubeHeight + tubeGap;
    for (var r = 0; r < row; r++) {
      y += rowHeight(r) + shelfHeight + rowGap;
    }
    return y + rowHeight(row) / 2;
  }

  static int chapterOf(int level) => (level - 1) ~/ levelsPerChapter;

  static int chapterCount(int levels) =>
      (levels + levelsPerChapter - 1) ~/ levelsPerChapter;

  static bool isBoss(int level) => LevelCurve.slotFor(level) == LevelSlot.boss;
}
