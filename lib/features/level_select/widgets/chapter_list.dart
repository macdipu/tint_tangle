import 'package:flutter/widgets.dart';
import 'package:tint_tangle/features/level_select/cubit/progress_cubit.dart';
import 'package:tint_tangle/features/level_select/widgets/chapter_layout.dart';
import 'package:tint_tangle/features/level_select/widgets/chapter_shelf.dart';

/// Lazy list of chapter shelves that opens with the current level in view.
class ChapterList extends StatefulWidget {
  const ChapterList({
    required this.progress,
    required this.levelCount,
    required this.onOpenLevel,
    super.key,
  });

  final ProgressState progress;
  final int levelCount;
  final ValueChanged<int> onOpenLevel;

  @override
  State<ChapterList> createState() => _ChapterListState();
}

class _ChapterListState extends State<ChapterList> {
  ScrollController? _controller;
  ChapterLayout? _layout;
  double _viewport = 0;

  int get _chapters => ChapterLayout.chapterCount(widget.levelCount);

  /// Scroll offset that centres the current level's row, clamped so the
  /// list never opens overscrolled.
  double _targetOffset(ChapterLayout layout, double viewport) {
    final level = widget.progress.nextLevel.clamp(1, widget.levelCount);
    final chapterTop =
        ChapterLayout.listPadding +
        ChapterLayout.chapterOf(level) * layout.extent;
    final y = chapterTop + layout.rowCenterInChapter(level) - viewport / 2;
    final max =
        _chapters * layout.extent + 2 * ChapterLayout.listPadding - viewport;
    return y.clamp(0, max < 0 ? 0 : max);
  }

  @override
  void didUpdateWidget(ChapterList oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Progress can finish loading after the page opened at level 1.
    if (!oldWidget.progress.loaded && widget.progress.loaded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final controller = _controller;
        final layout = _layout;
        if (!mounted || controller == null || !controller.hasClients) return;
        if (layout == null) return;
        controller.jumpTo(_targetOffset(layout, _viewport));
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final layout = _layout = ChapterLayout(box.maxWidth);
        _viewport = box.maxHeight;
        final controller = _controller ??= ScrollController(
          initialScrollOffset: _targetOffset(layout, box.maxHeight),
        );
        return ListView.builder(
          controller: controller,
          padding: const EdgeInsets.symmetric(
            vertical: ChapterLayout.listPadding,
          ),
          itemExtent: layout.extent,
          itemCount: _chapters,
          itemBuilder: (context, i) => RepaintBoundary(
            child: ChapterShelf(
              chapter: i,
              levelCount: widget.levelCount,
              progress: widget.progress,
              layout: layout,
              onOpenLevel: widget.onOpenLevel,
            ),
          ),
        );
      },
    );
  }
}
