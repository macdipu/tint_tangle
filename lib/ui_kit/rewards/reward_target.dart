import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:tint_tangle/ui_kit/rewards/reward_kind.dart';

/// Where flying rewards land, and how much of a counter's value is still
/// "in the air".
///
/// Counters create one (or take one from their owner) and register it, so a
/// `RewardBurst` started anywhere finds the visible counter with
/// [RewardTarget.active]. While coins fly the burst [hold]s the amount, the
/// counter shows `value - pending`, and each landing coin [release]s its
/// share so the number counts up as coins arrive.
///
/// Every method is a no-op after [dispose], so a burst outliving its page
/// never throws.
class RewardTarget extends ChangeNotifier {
  RewardTarget(this.kind);

  final RewardKind kind;

  /// Put on the widget coins should fly into (the counter's icon).
  final GlobalKey anchorKey = GlobalKey(debugLabel: 'RewardTarget');

  int _pending = 0;
  bool _disposed = false;

  // Last registered wins: a popup's counter mounts after the HUD's, so
  // rewards fly to the one on top.
  static final Map<RewardKind, List<RewardTarget>> _registry = {};

  /// The most recently registered target of [kind] that is on screen.
  static RewardTarget? active(RewardKind kind) {
    final list = _registry[kind];
    if (list == null) return null;
    for (var i = list.length - 1; i >= 0; i--) {
      if (list[i].globalRect != null) return list[i];
    }
    return null;
  }

  /// Amount still flying toward this target.
  int get pending => _pending;

  bool get isDisposed => _disposed;

  /// The anchor's rect in global coordinates, or null when not laid out.
  Rect? get globalRect {
    if (_disposed) return null;
    final object = anchorKey.currentContext?.findRenderObject();
    if (object is! RenderBox || !object.attached || !object.hasSize) {
      return null;
    }
    return object.localToGlobal(Offset.zero) & object.size;
  }

  void register() {
    if (_disposed) return;
    final list = _registry.putIfAbsent(kind, () => []);
    if (!list.contains(this)) list.add(this);
  }

  void unregister() {
    final list = _registry[kind];
    if (list == null) return;
    list.remove(this);
    if (list.isEmpty) _registry.remove(kind);
  }

  /// Keeps [amount] off the shown value until it is [release]d.
  void hold(int amount) {
    if (_disposed || amount <= 0) return;
    _pending += amount;
    notifyListeners();
  }

  /// Lets [amount] of a [hold] show (a coin landed).
  void release(int amount) {
    if (_disposed || amount <= 0 || _pending == 0) return;
    _pending = math.max(0, _pending - amount);
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    unregister();
    super.dispose();
  }
}
