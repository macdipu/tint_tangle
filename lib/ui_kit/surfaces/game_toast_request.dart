import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/surfaces/game_toast_icon.dart';

/// One message for the `GameToastHost` to show.
@immutable
class GameToastRequest {
  const GameToastRequest({
    required this.message,
    this.icon = GameToastIcon.info,
    this.actionLabel,
    this.onAction,
    this.duration,
    this.owner,
  });

  final String message;
  final GameToastIcon icon;

  /// Label of the single optional action ("Watch ad").
  final String? actionLabel;
  final VoidCallback? onAction;

  /// How long it stays. Defaults to 2.5 s, or 4 s when it has an action so
  /// there is time to reach the button.
  final Duration? duration;

  /// The context that asked for the toast. When it is gone (the player left
  /// the page) the action no longer runs: it would act on a disposed page.
  final BuildContext? owner;

  static const shortDuration = Duration(milliseconds: 2500);
  static const actionDuration = Duration(seconds: 4);

  bool get hasAction => actionLabel != null && onAction != null;

  Duration get effectiveDuration =>
      duration ?? (hasAction ? actionDuration : shortDuration);
}
