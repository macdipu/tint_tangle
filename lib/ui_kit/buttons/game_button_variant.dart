/// Colour roles of a `GameButton`: each maps to a generated candy button.
enum GameButtonVariant {
  /// Main action (Play, Next, Collect).
  primary('assets/images/ui/button_green.png'),

  /// Other actions (Levels, Restart).
  secondary('assets/images/ui/button_purple.png'),

  /// Neutral helpers (Undo, Daily Challenge).
  info('assets/images/ui/button_blue.png'),

  /// Rewards and the Store (Shop, Daily reward, x2 coins).
  gold('assets/images/ui/button_gold.png'),

  /// Destructive or costly choices (Quit level, Reset progress).
  danger('assets/images/kit/button_red.png');

  GameButtonVariant(this.asset);

  final String asset;
}
