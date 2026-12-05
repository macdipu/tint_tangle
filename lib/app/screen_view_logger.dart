import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:tint_tangle/services/analytics/analytics_service.dart';

/// Logs `screen_view` whenever [router] lands on a different screen, with
/// the route pattern (`/play/:level`, not `/play/57`) so screens group in
/// dashboards. Level numbers are in the level events already.
class ScreenViewLogger extends StatefulWidget {
  const ScreenViewLogger({
    required this.router,
    required this.analytics,
    required this.child,
    super.key,
  });

  final GoRouter router;
  final AnalyticsService analytics;
  final Widget child;

  @override
  State<ScreenViewLogger> createState() => _ScreenViewLoggerState();
}

class _ScreenViewLoggerState extends State<ScreenViewLogger> {
  String? _last;

  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_changed);
    _changed();
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final config = widget.router.routerDelegate.currentConfiguration;
    if (config.isEmpty) return;
    final screen = config.fullPath.isEmpty ? '/' : config.fullPath;
    if (screen == _last) return;
    _last = screen;
    unawaited(
      widget.analytics.log(AnalyticsEvents.screenView, {'screen': screen}),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
