import 'dart:ui';

/// Sizes and 9-slice insets shared by the surface art generator
/// (`tool/asset_gen/painters/kit_surfaces_painters.dart`) and the widgets
/// that draw it, so changing a painter cannot silently break the slicing.
///
/// Every size is in logical pixels; the PNGs are written at [pixelRatio]x
/// and loaded with the same scale, so they stay sharp on xxhdpi phones.
abstract final class SurfaceArt {
  static const double pixelRatio = 3;

  static const _dir = 'assets/images/kit';

  // Panel: frame plus a drop shadow margin; the centre stretches.
  static const panelWood = '$_dir/panel_wood.png';
  static const panelBrass = '$_dir/panel_brass.png';
  static const panelSize = Size(120, 120);

  /// Space taken by the shadow margin and the frame on each side.
  static const double panelFrame = 26;

  /// The stretchable middle of the panel art. Corners (rivets, bevels) sit
  /// outside it and never scale.
  static const panelCenterSlice = Rect.fromLTRB(40, 40, 80, 80);

  // Ribbon: only the middle of the band stretches, the folded ends keep
  // their shape. Height is fixed.
  static const ribbon = '$_dir/ribbon.png';
  static const double ribbonHeight = 60;
  static const ribbonSize = Size(200, ribbonHeight);
  static const ribbonCenterSlice = Rect.fromLTRB(64, 0, 136, 60);

  /// Horizontal space the folded ends take; the label stays inside it.
  static const double ribbonEnd = 46;

  // Round red close button.
  static const closeButton = '$_dir/close_button.png';
  static const double closeButtonSize = 44;

  // Toast icons (the coin icon already exists in assets/images/icons).
  static const toastAd = '$_dir/toast_ad.png';
  static const toastInfo = '$_dir/toast_info.png';
  static const toastCoin = 'assets/images/icons/icon_coin.png';
  static const double toastIconSize = 32;
}
