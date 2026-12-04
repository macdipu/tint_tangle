import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tells [onRect] where its child sits on screen (global logical pixels)
/// after every frame in which that changed. The game uses it to keep the
/// board clear of the Flutter HUD and helper bar on any screen size.
class ReportRect extends SingleChildRenderObjectWidget {
  const ReportRect({required this.onRect, super.child, super.key});

  final ValueChanged<Rect> onRect;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderReportRect(onRect);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderReportRect).onRect = onRect;
  }
}

class _RenderReportRect extends RenderProxyBox {
  _RenderReportRect(this.onRect);

  ValueChanged<Rect> onRect;
  Rect? _last;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final rect = localToGlobal(Offset.zero) & size;
    if (rect == _last) return;
    _last = rect;
    // Reported after the frame: the listener may change other layouts.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) onRect(rect);
    });
  }
}
