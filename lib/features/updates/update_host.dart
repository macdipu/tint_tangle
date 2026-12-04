import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/services/updates/update_service.dart';
import 'package:tint_tangle/ui_kit/ui_kit.dart';

/// Checks Play for a newer version a few seconds after launch and on each
/// return to the app. Normal updates download in the background and then
/// offer a restart in a toast; the player picks the moment. Only critical
/// releases (priority 4+) take over the screen.
class UpdateHost extends StatefulWidget {
  const UpdateHost({
    required this.child,
    this.firstCheckDelay = const Duration(seconds: 5),
    super.key,
  });

  final Widget child;

  /// Lets launch, the ad consent form and the daily popup settle first.
  final Duration firstCheckDelay;

  @override
  State<UpdateHost> createState() => _UpdateHostState();
}

class _UpdateHostState extends State<UpdateHost> {
  late final UpdateService _service = context.read<UpdateService>();
  late final AppLifecycleListener _listener;
  Timer? _first;
  bool _busy = false;

  /// One flexible download per run; Play keeps it if the app restarts.
  bool _downloadStarted = false;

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
      switch (UpdatePolicy.decide(check)) {
        case UpdateAction.none:
          break;
        case UpdateAction.install:
          _offerRestart();
        case UpdateAction.immediate:
          await _service.updateNow();
        case UpdateAction.flexible:
          if (_downloadStarted) break;
          _downloadStarted = true;
          if (await _service.downloadFlexible()) _offerRestart();
      }
    } finally {
      _busy = false;
    }
  }

  void _offerRestart() {
    if (!mounted) return;
    GameToast.show(
      context,
      message: 'A new version is ready.',
      actionLabel: 'Restart',
      onAction: () => unawaited(_service.install()),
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
