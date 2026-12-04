import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tells [onRect] where its child sits relative to [relativeTo] (logical
/// pixels of that box) after every frame in which that changed. The game
/// uses it to keep the board clear of the Flutter HUD and helper bar on any
/// screen size.
///
/// Measured against the game's own box, not the screen: on tablets the
/// whole UI is scaled (GameUiScale), and screen pixels would then not match
/// game coordinates.
class ReportRect extends SingleChildRenderObjectWidget {
  const ReportRect({
    required this.onRect,
    required this.relativeTo,
    super.child,
    super.key,
  });

  final ValueChanged<Rect> onRect;

  /// The widget whose coordinates [onRect] is given in (the GameWidget's
  /// parent box).
  final GlobalKey relativeTo;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportRect(onRect, relativeTo);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderReportRect)
      ..onRect = onRect
      ..relativeTo = relativeTo;
  }
}

class _RenderReportRect extends RenderProxyBox {
  _RenderReportRect(this.onRect, this.relativeTo);

  ValueChanged<Rect> onRect;
  GlobalKey relativeTo;
  Rect? _last;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final ancestor = relativeTo.currentContext?.findRenderObject();
    if (ancestor == null || !ancestor.attached) return;
    final rect = localToGlobal(Offset.zero, ancestor: ancestor) & size;
    if (rect == _last) return;
    _last = rect;
    // Reported after the frame: the listener may change other layouts.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) onRect(rect);
    });
  }
}
