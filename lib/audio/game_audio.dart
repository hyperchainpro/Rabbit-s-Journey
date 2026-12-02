import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'chiptune.dart';

/// The two music loops the game uses.
enum MusicTrack { menu, play }

/// Plays the generated soundtrack and effects.
///
/// All audio is synthesised by [Chiptune] on start-up, so the app ships no
/// media files. Everything is best-effort: if the platform plugin is missing
/// (widget tests, an unsupported platform) the game keeps running silently.
class GameAudio {
  GameAudio._();

  static final GameAudio instance = GameAudio._();

  static const double _musicVolume = 0.55;
  static const double _sfxVolume = 0.75;

  final Map<ChiptuneEffect, AudioPlayer> _sfxPlayers =
      <ChiptuneEffect, AudioPlayer>{};
  final Map<String, Source> _sources = <String, Source>{};

  AudioPlayer? _musicPlayer;
  MusicTrack? _track;
  bool _enabled = true;
  bool _musicEnabled = true;
  bool _ready = false;
  bool _suspended = false;
  bool _musicPlaying = false;
  Future<void>? _initFuture;

  bool get enabled => _enabled;
  bool get musicEnabled => _musicEnabled;

  /// Renders the whole soundtrack once and prepares the players. Safe to call
  /// repeatedly; the work happens on a background isolate.
  Future<void> init({required bool enabled}) {
    _enabled = enabled;
    return _initFuture ??= _prepare();
  }

  Future<void> _prepare() async {
    try {
      final bytes = await compute(_renderSoundtrack, 0);
      _sources.addAll(_buildSources(bytes));
      _ready = true;
    } catch (error, stack) {
      // Audio must never take the game down.
      debugPrint('GameAudio unavailable: $error\n$stack');
    }
  }

  Map<String, Source> _buildSources(Map<String, Uint8List> bytes) {
    final sources = <String, Source>{};
    if (kIsWeb) {
      for (final entry in bytes.entries) {
        sources[entry.key] = BytesSource(entry.value);
      }
      return sources;
    }
    for (final entry in bytes.entries) {
      try {
        final file = File(
          '${Directory.systemTemp.path}/rabbits_journey_${entry.key}.wav',
        );
        file.writeAsBytesSync(entry.value, flush: false);
        sources[entry.key] = DeviceFileSource(file.path);
      } catch (_) {
        sources[entry.key] = BytesSource(entry.value);
      }
    }
    return sources;
  }

  /// Starts (or switches to) a looping track. Music follows its own switch,
  /// so turning sound effects off never silences the soundtrack.
  Future<void> playMusic(MusicTrack track) async {
    _track = track;
    if (!_musicEnabled || _suspended) return;
    await init(enabled: _enabled);
    if (!_ready) return;
    final source = _sources[track.name];
    if (source == null) return;
    try {
      final player = _musicPlayer ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_musicVolume);
      await player.stop();
      await player.play(source);
      _musicPlaying = true;
    } catch (error) {
      _musicPlaying = false;
      debugPrint('Music failed: $error');
    }
  }

  /// Browsers only allow sound after the first tap or key press. The menu asks
  /// for music before that gesture exists, so the request is silently dropped;
  /// this retries it once the player actually touches the screen. It is a
  /// no-op on Android and when music is already running.
  Future<void> unlockMusic() async {
    if (_musicPlaying || !_musicEnabled || _suspended) return;
    final track = _track;
    if (track == null) return;
    await playMusic(track);
  }

  Future<void> stopMusic() async {
    _musicPlaying = false;
    try {
      await _musicPlayer?.stop();
    } catch (_) {
      // Ignore: nothing is playing.
    }
  }

  /// The dedicated music switch in Settings. Effects keep following [sound].
  Future<void> setMusicEnabled(bool value) async {
    if (_musicEnabled == value) return;
    _musicEnabled = value;
    if (!value) {
      await stopMusic();
      return;
    }
    final track = _track;
    if (track != null && !_suspended) await playMusic(track);
  }

  /// Sound-effect mute. Music has its own switch ([setMusicEnabled]).
  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    if (!value) {
      for (final player in _sfxPlayers.values) {
        unawaited(player.stop().catchError((_) {}));
      }
    }
  }

  /// Android keeps playing when the app is backgrounded unless the track is
  /// stopped explicitly.
  Future<void> handleLifecycle(bool foreground) async {
    _suspended = !foreground;
    if (!foreground) {
      await stopMusic();
      return;
    }
    final track = _track;
    if (track != null && _musicEnabled) await playMusic(track);
  }

  void playEffect(ChiptuneEffect effect) {
    if (!_ready || !_enabled || _suspended) return;
    final source = _sources[effect.name];
    if (source == null) return;
    final player = _sfxPlayers.putIfAbsent(
      effect,
      () => AudioPlayer()..setReleaseMode(ReleaseMode.stop),
    );
    unawaited(
      player
          .play(source, volume: _sfxVolume)
          .catchError((Object error) => debugPrint('SFX failed: $error')),
    );
  }
}

/// Runs on a background isolate: builds every WAV buffer in one go.
Map<String, Uint8List> _renderSoundtrack(int _) {
  final bytes = <String, Uint8List>{
    MusicTrack.menu.name: Chiptune.menuTheme(),
    MusicTrack.play.name: Chiptune.playTheme(),
  };
  for (final effect in ChiptuneEffect.values) {
    bytes[effect.name] = Chiptune.effect(effect);
  }
  return bytes;
}
