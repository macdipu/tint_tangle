import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/services/ads/ads_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Small button that reopens the ads consent form. Shown only where the law
/// requires the choice (UMP says so); elsewhere it takes no space.
class PrivacyChoicesButton extends StatefulWidget {
  const PrivacyChoicesButton({super.key});

  @override
  State<PrivacyChoicesButton> createState() => _PrivacyChoicesButtonState();
}

class _PrivacyChoicesButtonState extends State<PrivacyChoicesButton> {
  // Asked once per visit, not on every rebuild of the page.
  late final Future<bool> _required = context
      .read<AdsService>()
      .privacyOptionsRequired();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _required,
      builder: (context, snap) {
        if (snap.data != true) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Center(
            child: GameButton(
              label: 'Ad privacy choices',
              variant: GameButtonVariant.info,
              width: 240,
              onPressed: context.read<AdsService>().showPrivacyOptions,
            ),
          ),
        );
      },
    );
  }
}
