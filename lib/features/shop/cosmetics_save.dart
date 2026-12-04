import 'package:equatable/equatable.dart';
import 'package:tint_tangle/features/shop/cosmetics.dart';

/// Owned backgrounds and the one equipped, in the old shop's short ids
/// (`forest`, not `bg.forest`). The P2 store reads catalog ids directly.
class CosmeticsSave extends Equatable {
  const CosmeticsSave({
    this.ownedBackgrounds = const {Cosmetics.defaultBackgroundId},
    this.background = Cosmetics.defaultBackgroundId,
  });

  final Set<String> ownedBackgrounds;
  final String background;

  @override
  List<Object?> get props => [ownedBackgrounds, background];
}
