import 'package:tint_tangle/services/audio/audio_service.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_art.dart';

/// What a counter shows and a burst flies: picks the icon and the sound.
enum RewardKind {
  coin(RewardArt.coin, Sfx.coin),
  star(RewardArt.star, Sfx.star);

  RewardKind(this.asset, this.sfx);

  final String asset;
  final Sfx sfx;
}
