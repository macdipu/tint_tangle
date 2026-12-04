import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tint_tangle/features/settings/cubit/settings_cubit.dart';
import 'package:tint_tangle/services/audio/music_service.dart';

/// Plays the music loop while the player wants it and the app is in front.
///
/// Follows `SettingsCubit.state.musicOn` live and pauses whenever the app
/// leaves the foreground (inactive, hidden, paused). Android full-screen ads
/// run in their own activity, which makes the app inactive, so this also
/// keeps music from playing over an ad.
class MusicHost extends StatefulWidget {
  const MusicHost({
    required this.child,
    this.service,
    this.volume = defaultMusicVolume,
    super.key,
  });

  /// Defaults to [FlameMusicService], owned and disposed by this widget.
  final MusicService? service;
  final double volume;
  final Widget child;

  @override
  State<MusicHost> createState() => _MusicHostState();
}

class _MusicHostState extends State<MusicHost> {
  late final MusicService _music = widget.service ?? FlameMusicService();
  late final AppLifecycleListener _lifecycle;
  late bool _wanted;
  late bool _foreground;

  @override
  void initState() {
    super.initState();
    _wanted = context.read<SettingsCubit>().state.musicOn;
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        _foreground = _isForeground(state);
        _sync();
      },
    );
    unawaited(_music.setVolume(widget.volume));
    _sync();
  }

  // Before the first lifecycle event the state is null: treat as in front.
  static bool _isForeground(AppLifecycleState? state) =>
      state == null || state == AppLifecycleState.resumed;

  void _sync() {
    final playback = _music.playback;
    if (!_wanted) {
      if (playback != MusicPlayback.stopped) unawaited(_music.stop());
    } else if (!_foreground) {
      if (playback == MusicPlayback.playing) unawaited(_music.pause());
    } else if (playback == MusicPlayback.paused) {
      unawaited(_music.resume());
    } else if (playback == MusicPlayback.stopped) {
      unawaited(_music.start());
    }
  }

  @override
  void didUpdateWidget(MusicHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.volume != widget.volume) {
      unawaited(_music.setVolume(widget.volume));
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(widget.service == null ? _music.dispose() : _music.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (a, b) => a.musicOn != b.musicOn,
      listener: (_, state) {
        _wanted = state.musicOn;
        _sync();
      },
      child: widget.child,
    );
  }
}
