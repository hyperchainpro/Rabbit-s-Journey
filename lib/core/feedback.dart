import 'package:flutter/services.dart';

import '../audio/chiptune.dart';
import '../audio/game_audio.dart';

/// Audio + haptics facade.
///
/// Sound is synthesised by [GameAudio] (no media files ship with the app) and
/// every call is gated by the player's settings switch.
class GameFeedback {
  GameFeedback(this._soundOn, this._vibrationOn);

  final bool Function() _soundOn;
  final bool Function() _vibrationOn;

  void _fx(ChiptuneEffect effect) {
    if (!_soundOn()) return;
    GameAudio.instance.playEffect(effect);
  }

  /// Web has no haptics channel, so vibration is skipped instead of throwing
  /// MissingPluginException in the console.
  void _buzz(Future<void> Function() action) {
    if (!_vibrationOn()) return;
    action().catchError((Object _) {});
  }

  void jump() => _fx(ChiptuneEffect.jump);
  void doubleJump() => _fx(ChiptuneEffect.doubleJump);
  void dash() => _fx(ChiptuneEffect.dash);
  void collect() => _fx(ChiptuneEffect.coin);
  void star() => _fx(ChiptuneEffect.star);
  void checkpoint() => _fx(ChiptuneEffect.checkpoint);
  void powerUp() => _fx(ChiptuneEffect.power);

  void hurt() {
    _buzz(HapticFeedback.mediumImpact);
    _fx(ChiptuneEffect.hurt);
  }

  void shieldBreak() {
    _buzz(HapticFeedback.lightImpact);
    _fx(ChiptuneEffect.shield);
  }

  void complete() {
    _buzz(HapticFeedback.mediumImpact);
    _fx(ChiptuneEffect.complete);
  }

  void gameOver() {
    _buzz(HapticFeedback.heavyImpact);
    _fx(ChiptuneEffect.gameOver);
  }
}
