import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/updates/update_status.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// A row that appears while a newer version waits on Play: Update starts
/// the background download and restarts into it once ready.
class UpdateRow extends StatelessWidget {
  const UpdateRow({super.key});

  Future<void> _update(UpdateStatus status) async {
    if (await status.download()) await status.install();
  }

  @override
  Widget build(BuildContext context) {
    final status = context.read<UpdateStatus>();
    return ListenableBuilder(
      listenable: status.changes,
      builder: (context, _) {
        if (!status.available) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'A new version is available',
                  style: GameTextStyles.body,
                ),
              ),
              GameButton(
                label: status.downloading
                    ? 'Downloading'
                    : status.ready
                    ? 'Restart'
                    : 'Update',
                width: 150,
                semanticLabel: 'Update the game',
                onPressed: status.downloading
                    ? null
                    : () => unawaited(_update(status)),
              ),
            ],
          ),
        );
      },
    );
  }
}
