import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'audio/game_audio.dart';
import 'core/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = await AppState.load();

  // The soundtrack is generated on a background isolate, so it must not delay
  // the first frame.
  unawaited(GameAudio.instance.init(enabled: state.soundOn));
  unawaited(GameAudio.instance.setMusicEnabled(state.musicOn));
  unawaited(GameAudio.instance.playMusic(MusicTrack.menu));
  state.addListener(() {
    unawaited(GameAudio.instance.setEnabled(state.soundOn));
    unawaited(GameAudio.instance.setMusicEnabled(state.musicOn));
  });
  AppLifecycleListener(
    onHide: () => unawaited(GameAudio.instance.handleLifecycle(false)),
    onShow: () => unawaited(GameAudio.instance.handleLifecycle(true)),
  );

  runApp(RabbitApp(state: state));
}
