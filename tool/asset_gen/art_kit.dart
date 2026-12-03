import 'dart:io';
import 'dart:ui';

/// Renders [paint] into a PNG file.
///
/// [paint] always draws in the [design] coordinate space; the canvas is
/// scaled so the same painter can export several output sizes.
Future<void> writePng(
  String path, {
  required Size design,
  required void Function(Canvas canvas, Size size) paint,
  Size? out,
}) async {
  final size = out ?? design;
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(size.width / design.width, size.height / design.height);
  paint(canvas, design);
  final image = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final data = await image.toByteData(format: ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
  image.dispose();
}

const white = Color(0xFFFFFFFF);
const black = Color(0xFF000000);

/// Mixes [c] toward white by [t] (0 to 1), keeping alpha.
Color lighten(Color c, double t) => Color.lerp(c, white, t)!;

/// Mixes [c] toward black by [t] (0 to 1), keeping alpha.
Color darken(Color c, double t) => Color.lerp(c, black, t)!;

/// [c] with the given opacity 0 to 1.
Color alpha(Color c, double a) => c.withValues(alpha: a);

/// Soft blurred shadow of [path].
void drawShadow(
  Canvas canvas,
  Path path, {
  double blur = 12,
  double opacity = 0.4,
  Offset offset = const Offset(0, 8),
}) {
  canvas.drawPath(
    path.shift(offset),
    Paint()
      ..color = alpha(black, opacity)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );
}
