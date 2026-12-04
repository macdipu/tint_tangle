import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Makes the game look the same on every screen: on large screens
/// (tablets) the whole UI is laid out on a phone-sized canvas and scaled
/// up, instead of phone-sized buttons floating on a huge screen.
///
/// Phones get a factor of 1 and pass through untouched. Sits at the app
/// root, above the navigator, so pages, sheets, popups, toasts and the
/// Flame board all scale together and taps land where they are drawn.
class GameUiScale extends StatelessWidget {
  const GameUiScale({required this.child, super.key});

  /// Short side (logical pixels) the layouts are designed for.
  static const designShortSide = 430.0;

  /// Upper bound, so very large screens do not get cartoonish buttons.
  static const maxFactor = 1.6;

  final Widget child;

  /// How much to enlarge the UI on a screen of [size].
  static double factorFor(Size size) =>
      (size.shortestSide / designShortSide).clamp(1.0, maxFactor);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final factor = factorFor(media.size);
    if (factor == 1.0) return child;
    EdgeInsets shrink(EdgeInsets e) => e / factor;
    return _ScaledBox(
      factor: factor,
      child: MediaQuery(
        data: media.copyWith(
          size: media.size / factor,
          // Images still pick the sharp asset variant for the real screen.
          devicePixelRatio: media.devicePixelRatio * factor,
          padding: shrink(media.padding),
          viewPadding: shrink(media.viewPadding),
          viewInsets: shrink(media.viewInsets),
          systemGestureInsets: shrink(media.systemGestureInsets),
        ),
        child: child,
      ),
    );
  }
}

/// Lays its child out at 1/[factor] of the space and draws it [factor]
/// times larger. Unlike Transform.scale, layout and hit testing agree.
class _ScaledBox extends SingleChildRenderObjectWidget {
  const _ScaledBox({required this.factor, super.child});

  final double factor;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderScaledBox(factor);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderScaledBox).factor = factor;
  }
}

class _RenderScaledBox extends RenderProxyBox {
  _RenderScaledBox(this._factor);

  double _factor;
  double get factor => _factor;
  set factor(double value) {
    if (value == _factor) return;
    _factor = value;
    markNeedsLayout();
  }

  BoxConstraints _inner(BoxConstraints c) => BoxConstraints(
    minWidth: c.minWidth / _factor,
    maxWidth: c.maxWidth / _factor,
    minHeight: c.minHeight / _factor,
    maxHeight: c.maxHeight / _factor,
  );

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_inner(constraints), parentUsesSize: true);
    size = constraints.constrain(child.size * _factor);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    layer = context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.diagonal3Values(_factor, _factor, 1),
      (context, offset) => context.paintChild(child, offset),
      oldLayer: layer as TransformLayer?,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return constraints.constrain(
      child.getDryLayout(_inner(constraints)) * _factor,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: Matrix4.diagonal3Values(_factor, _factor, 1),
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.scaleByDouble(_factor, _factor, 1, 1);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      (child?.getMinIntrinsicWidth(height / _factor) ?? 0) * _factor;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (child?.getMaxIntrinsicWidth(height / _factor) ?? 0) * _factor;

  @override
  double computeMinIntrinsicHeight(double width) =>
      (child?.getMinIntrinsicHeight(width / _factor) ?? 0) * _factor;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      (child?.getMaxIntrinsicHeight(width / _factor) ?? 0) * _factor;
}
