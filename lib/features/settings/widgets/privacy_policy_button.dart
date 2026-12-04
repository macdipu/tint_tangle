import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/core/config/app_info.dart';
import 'package:tint_tangle/services/links/link_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Opens the hosted privacy policy in the browser (Play policy: the link
/// must be in the app). Takes no space until a URL is configured.
class PrivacyPolicyButton extends StatelessWidget {
  const PrivacyPolicyButton({super.key});

  @override
  Widget build(BuildContext context) {
    final uri = context.read<AppInfo>().privacyPolicy;
    if (uri == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Center(
        child: GameButton(
          label: 'Privacy policy',
          variant: GameButtonVariant.info,
          width: 240,
          onPressed: () => unawaited(_open(context, uri)),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    final opened = await context.read<LinkService>().open(uri);
    if (opened || !context.mounted) return;
    GameToast.show(context, message: 'Could not open the browser.');
  }
}
