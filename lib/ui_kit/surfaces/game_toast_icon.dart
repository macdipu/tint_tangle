import 'package:tint_tangle/ui_kit/surfaces/surface_art.dart';

/// Icon at the start of a `GameToast`.
enum GameToastIcon {
  coin(SurfaceArt.toastCoin),
  ad(SurfaceArt.toastAd),
  info(SurfaceArt.toastInfo);

  GameToastIcon(this.asset);

  final String asset;
}
