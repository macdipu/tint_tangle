import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Asks before coins are spent. Completes true only when the player taps
/// the buy button; closing the popup in any other way means no.
Future<bool> showBuyConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required int price,
  Widget? preview,
}) async {
  final yes = await showGamePopup<bool>(
    context,
    title: title,
    child: Builder(
      // The popup's own context: it pops the popup route, not the page.
      builder: (popup) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (preview != null) ...[preview, const SizedBox(height: 12)],
          Text(
            message,
            textAlign: TextAlign.center,
            style: GameTextStyles.body,
          ),
          const SizedBox(height: 16),
          GameButton(
            label: 'Buy',
            variant: GameButtonVariant.gold,
            price: price,
            onPressed: () => Navigator.of(popup).pop(true),
          ),
        ],
      ),
    ),
  );
  return yes ?? false;
}
