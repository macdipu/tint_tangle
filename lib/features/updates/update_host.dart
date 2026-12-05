import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/updates/update_status.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Checks Play for a newer version a few seconds after launch and on each
/// return to the app, and tells the player: once per run a popup asks
/// "Update now?" (Later keeps playing; Settings then shows an Update row
/// and the menu's Settings button a badge). An accepted update downloads in
/// the background and then offers a restart. Only critical releases
/// (priority 4+) take over the screen.
class UpdateHost extends StatefulWidget {
  const UpdateHost({
    required this.child,
    this.firstCheckDelay = const Duration(seconds: 5),
    this.navigatorContext,
    super.key,
  });

  final Widget child;

  /// Lets launch, the ad consent form and the daily popup settle first.
  final Duration firstCheckDelay;

  /// A context under the app's navigator, for the popup. This host sits
  /// above the navigator; without one the question comes as a toast.
  final BuildContext? Function()? navigatorContext;

  @override
  State<UpdateHost> createState() => _UpdateHostState();
}

class _UpdateHostState extends State<UpdateHost> {
  late final UpdateService _service = context.read<UpdateService>();
  late final UpdateStatus _status = context.read<UpdateStatus>();
  late final AppLifecycleListener _listener;
  Timer? _first;
  bool _busy = false;

  /// The player is asked once per run; Settings keeps the way open.
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    _first = Timer(widget.firstCheckDelay, () => unawaited(_check()));
    _listener = AppLifecycleListener(onResume: () => unawaited(_check()));
  }

  Future<void> _check() async {
    if (_busy || !mounted) return;
    _busy = true;
    try {
      final check = await _service.check();
      _status.update(check);
      switch (UpdatePolicy.decide(check)) {
        case UpdateAction.none:
          break;
        case UpdateAction.install:
          _offerRestart();
        case UpdateAction.immediate:
          await _service.updateNow();
        case UpdateAction.flexible:
          if (_asked || _status.downloading) break;
          _asked = true;
          if (await _ask()) await _download();
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _download() async {
    if (await _status.download()) _offerRestart();
  }

  /// True when the player chose to update now.
  Future<bool> _ask() async {
    if (!mounted) return false;
    final nav = widget.navigatorContext?.call();
    if (nav == null || !nav.mounted) {
      GameToast.show(
        context,
        message: 'A new version is on Google Play.',
        actionLabel: 'Update',
        onAction: () => unawaited(_download()),
        duration: const Duration(seconds: 10),
      );
      return false;
    }
    final yes = await showGamePopup<bool>(
      nav,
      title: 'New version',
      child: const _UpdateAsk(),
    );
    return yes ?? false;
  }

  void _offerRestart() {
    if (!mounted) return;
    GameToast.show(
      context,
      message: 'A new version is ready.',
      actionLabel: 'Restart',
      onAction: () => unawaited(_status.install()),
      duration: const Duration(seconds: 8),
    );
  }

  @override
  void dispose() {
    _first?.cancel();
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _UpdateAsk extends StatelessWidget {
  const _UpdateAsk();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'A newer Tint Tangle is on Google Play. It downloads while you '
          'play; your progress stays.',
          textAlign: TextAlign.center,
          style: GameTextStyles.body,
        ),
        const SizedBox(height: 14),
        GameButton(
          label: 'Update',
          width: 220,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: 8),
        GameButton(
          label: 'Later',
          variant: GameButtonVariant.secondary,
          width: 220,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }
}
