import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../ads/ad_service.dart';
import '../audio/game_audio.dart';
import '../core/app_state.dart';
import '../core/app_strings.dart';
import '../core/feedback.dart';
import '../core/palette.dart';
import '../game/rabbit_game.dart';
import 'control_pad.dart';
import 'virtual_joystick.dart';
import 'widgets.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.levelIndex});

  final int levelIndex;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late AppState _app;
  late RabbitGame _game;
  late GameFeedback _feedback;
  bool _initialised = false;
  bool _isNewBest = false;
  final Set<LogicalKeyboardKey> _pressed = <LogicalKeyboardKey>{};

  static final Set<LogicalKeyboardKey> _jumpKeys = {
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.keyW,
  };
  static final Set<LogicalKeyboardKey> _leftKeys = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.keyA,
  };
  static final Set<LogicalKeyboardKey> _rightKeys = {
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.keyD,
  };
  static final Set<LogicalKeyboardKey> _dashKeys = {
    LogicalKeyboardKey.shiftLeft,
    LogicalKeyboardKey.shiftRight,
    LogicalKeyboardKey.keyX,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialised) return;
    _initialised = true;
    _app = AppStateScope.of(context);
    _feedback = GameFeedback(() => _app.soundOn, () => _app.vibrationOn);
    _game = RabbitGame(
      levelIndex: widget.levelIndex,
      state: _app,
      feedback: _feedback,
      onCompleted: _handleCompleted,
      onExitToMenu: () {
        if (mounted) Navigator.of(context).pop();
      },
      onNextLevel: _goToNextLevel,
    );
    HardwareKeyboard.instance.addHandler(_handleKey);
    unawaited(GameAudio.instance.playMusic(MusicTrack.play));
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    // Back to the calmer menu loop once the level is closed.
    unawaited(GameAudio.instance.playMusic(MusicTrack.menu));
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  bool _handleKey(KeyEvent event) {
    if (!_initialised) return false;
    final key = event.logicalKey;

    if (event is KeyDownEvent) {
      if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.keyP) {
        _game.togglePause();
        return true;
      }
      if (_game.status != GameStatus.playing) return false;
      if (_leftKeys.contains(key) || _rightKeys.contains(key)) {
        _pressed.add(key);
        _game.setMoveAxis(_axisFromKeys());
        return true;
      }
      if (_jumpKeys.contains(key)) {
        _pressed.add(key);
        _game.jumpPressed();
        return true;
      }
      if (_dashKeys.contains(key)) {
        _game.dashPressed();
        return true;
      }
    } else if (event is KeyUpEvent) {
      if (_leftKeys.contains(key) || _rightKeys.contains(key)) {
        _pressed.remove(key);
        _game.setMoveAxis(_axisFromKeys());
        return true;
      }
      if (_jumpKeys.contains(key)) {
        _pressed.remove(key);
        _game.jumpReleased();
        return true;
      }
    }
    return false;
  }

  double _axisFromKeys() {
    final left = _pressed.any(_leftKeys.contains);
    final right = _pressed.any(_rightKeys.contains);
    return (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
  }

  void _handleCompleted(LevelResult result) {
    _isNewBest = result.score > _app.bestScore(result.levelIndex);
    _app.recordResult(
      levelIndex: result.levelIndex,
      score: result.score,
      stars: result.stars,
    );
    AdService.instance.notifyLevelCompleted();
  }

  Future<void> _restart() async {
    _pressed.clear();
    setState(() => _isNewBest = false);
    await _game.restart();
  }

  void _goToNextLevel() {
    final next = widget.levelIndex + 1;
    final navigator = Navigator.of(context);
    // An interstitial is only ever offered between levels, never mid-run and
    // never while the result panel is open. It is a no-op unless an ad
    // provider is registered and the frequency rules allow it.
    unawaited(AdService.instance.maybeShowInterstitial());
    if (next >= kLevelCount || !_app.isUnlocked(next)) {
      navigator.pop();
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => GameScreen(levelIndex: next)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          GameWidget(game: _game),
          Positioned.fill(
            child: ValueListenableBuilder<HudSnapshot>(
              valueListenable: _game.hud,
              builder: (context, hud, _) =>
                  _buildOverlay(context, strings, hud),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverlay(
    BuildContext context,
    AppStrings strings,
    HudSnapshot hud,
  ) {
    final playing = hud.status == GameStatus.playing;
    final active = playing || hud.status == GameStatus.paused;

    return SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (active)
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _topBar(context, strings, hud),
                    if (playing)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _ObjectiveBar(hud: hud),
                      ),
                    if (playing &&
                        (hud.speedActive ||
                            hud.shieldActive ||
                            hud.magnetActive))
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (hud.speedActive)
                                _PowerChip(text: strings.powerSpeed),
                              if (hud.shieldActive)
                                _PowerChip(text: strings.powerShield),
                              if (hud.magnetActive)
                                _PowerChip(text: strings.powerMagnet),
                            ],
                          ),
                        ),
                      ),
                    if (playing && hud.hint != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: _HintBanner(text: _hintText(strings, hud.hint!)),
                      ),
                  ],
                ),
              ),
            ),
          if (playing)
            Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 18, bottom: 18),
                child: VirtualJoystick(
                  size: _joystickSize(context),
                  semanticLabel: strings.moveHint,
                  onChanged: _game.setMoveAxis,
                ),
              ),
            ),
          if (playing)
            Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 20, bottom: 20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hud.allowDash) ...[
                      ControlPadButton(
                        glyph: PadGlyph.bolt,
                        tone: PadTone.dash,
                        semanticLabel: strings.dashHint,
                        size: 64,
                        enabled: hud.dashReady,
                        onDown: _game.dashPressed,
                      ),
                      const SizedBox(width: 16),
                    ],
                    ControlPadButton(
                      glyph: PadGlyph.jump,
                      tone: PadTone.jump,
                      semanticLabel: strings.jumpHint,
                      size: _jumpSize(context),
                      onDown: _game.jumpPressed,
                      onUp: _game.jumpReleased,
                    ),
                  ],
                ),
              ),
            ),
          if (hud.status == GameStatus.paused)
            _scrim(_pausePanel(context, strings)),
          if (hud.status == GameStatus.completed)
            _scrim(_resultPanel(context, strings)),
          if (hud.status == GameStatus.gameOver)
            _scrim(_gameOverPanel(context, strings)),
        ],
      ),
    );
  }

  /// The stick and the jump key scale with the screen so a small phone still
  /// gets a relaxed thumb reach instead of tiny targets.
  double _joystickSize(BuildContext context) {
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    return (shortest * 0.30).clamp(104.0, 150.0);
  }

  double _jumpSize(BuildContext context) {
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    return (shortest * 0.20).clamp(72.0, 104.0);
  }

  Widget _scrim(Widget child) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.55),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(
    BuildContext context,
    AppStrings strings,
    HudSnapshot hud,
  ) {
    final locale = Localizations.localeOf(context).languageCode;
    // Portrait phones need two compact rows, landscape keeps a single row.
    final compact = MediaQuery.sizeOf(context).width < 620;
    final levelPill = _HudPill(
      label: '${strings.level} ${widget.levelIndex + 1}/$kLevelCount',
    );
    final hearts = _Hearts(hearts: hud.hearts);
    final carrotPill = _HudPill(
      emoji: '🥕',
      label: '${hud.carrots}/${hud.totalCarrots}',
      highlight: hud.gateUnlocked,
    );
    final timePill = _HudPill(
      icon: Icons.timer_outlined,
      label: _formatTime(hud.elapsedSeconds),
    );
    final scorePill = _HudPill(
      label: NumberFormat.decimalPattern(locale).format(hud.score),
    );
    final pause = _RoundIconButton(
      icon: Icons.pause_rounded,
      tooltip: strings.pause,
      onTap: _game.pauseGame,
    );

    if (!compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          levelPill,
          const SizedBox(width: 8),
          hearts,
          const Spacer(),
          carrotPill,
          const SizedBox(width: 6),
          timePill,
          const SizedBox(width: 6),
          scorePill,
          const SizedBox(width: 6),
          pause,
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            levelPill,
            const SizedBox(width: 6),
            hearts,
            const Spacer(),
            scorePill,
            const SizedBox(width: 6),
            pause,
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            carrotPill,
            const SizedBox(width: 6),
            timePill,
            const Spacer(),
          ],
        ),
      ],
    );
  }

  String _hintText(AppStrings strings, HintTag tag) => switch (tag) {
        HintTag.speed => strings.powerSpeed,
        HintTag.shield => strings.powerShield,
        HintTag.magnet => strings.powerMagnet,
        HintTag.checkpoint => strings.checkpointReached,
        HintTag.gate => strings.needMoreCarrots,
        HintTag.crystal => strings.crystals,
      };

  Widget _pausePanel(BuildContext context, AppStrings strings) {
    return CozyPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.paused,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _game.togglePause,
              child: Text(strings.resume),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _restart,
              child: Text(strings.restart),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.quit),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultPanel(BuildContext context, AppStrings strings) {
    final result = _game.lastResult;
    if (result == null) return const SizedBox.shrink();
    final isVictory = result.levelIndex == kBonusLevelIndex;
    final hasNext = result.levelIndex + 1 < kLevelCount &&
        _app.isUnlocked(result.levelIndex + 1);

    return CozyPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isVictory ? strings.victory : strings.levelComplete,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          StarRow(earned: result.stars, size: 40, total: 3),
          if (_isNewBest) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                strings.newBest,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
          const SizedBox(height: 14),
          _ScoreRow(
            label: strings.collectBonus,
            value: result.collectScore,
          ),
          _ScoreRow(label: strings.timeBonus, value: result.timeBonus),
          if (result.enemyScore > 0)
            _ScoreRow(
              label: '${strings.score} · ${strings.hearts}',
              value: result.enemyScore,
            ),
          if (result.comboScore > 0)
            _ScoreRow(label: strings.comboBonus, value: result.comboScore),
          const Divider(height: 20),
          _ScoreRow(
            label: strings.yourScore,
            value: result.score,
            bold: true,
          ),
          const SizedBox(height: 8),
          Text(
            '${strings.carrots}: ${result.carrots}/${result.totalCarrots} · '
            '${strings.time}: ${_formatTime(result.seconds.round())}',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _restart,
                  child: Text(strings.retry),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: hasNext
                    ? FilledButton(
                        onPressed: _goToNextLevel,
                        child: Text(strings.nextLevel),
                      )
                    : FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(strings.backToLevels),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _gameOverPanel(BuildContext context, AppStrings strings) {
    return CozyPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.heart_broken_rounded,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 10),
          Text(
            strings.gameOver,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _restart,
              child: Text(strings.retry),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.backToLevels),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }
}

class _HudPill extends StatelessWidget {
  const _HudPill({
    this.label = '',
    this.emoji,
    this.icon,
    this.highlight = false,
  });

  final String label;
  final String? emoji;
  final IconData? icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final palette = CozyPalette.of(app.highContrast);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: highlight ? palette.accent : palette.cream,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: palette.outline, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (emoji != null) Text(emoji!, style: const TextStyle(fontSize: 14)),
          if (icon != null) Icon(icon, size: 16, color: palette.ink),
          if (emoji != null || icon != null) const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Carrot progress towards the gate. A slim bar reads faster than numbers at
/// a glance, and it only rebuilds when the HUD snapshot changes.
class _ObjectiveBar extends StatelessWidget {
  const _ObjectiveBar({required this.hud});

  final HudSnapshot hud;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    final required = hud.requiredCarrots <= 0 ? 1 : hud.requiredCarrots;
    final ratio = (hud.carrots / required).clamp(0.0, 1.0);
    final done = hud.gateUnlocked;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SizedBox(
        width: double.infinity,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: palette.cream.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.outline, width: 2),
          ),
          child: Row(
            children: [
              const Text('🥕', style: TextStyle(fontSize: 13)),
              const SizedBox(width: 7),
              Flexible(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: SizedBox(
                    height: 10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: palette.outline.withValues(alpha: 0.14),
                        ),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: ratio,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: done
                                    ? [palette.accent, palette.star]
                                    : [palette.primary, palette.grass],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                done ? '✓' : '${hud.carrots}/${hud.requiredCarrots}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: done ? palette.primaryDark : palette.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hearts extends StatelessWidget {
  const _Hearts({required this.hearts});

  final int hearts;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: palette.outline, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              i < hearts
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 16,
              color: palette.danger,
            ),
        ],
      ),
    );
  }
}

class _PowerChip extends StatelessWidget {
  const _PowerChip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: palette.crystal.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.outline, width: 2),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: palette.ink,
        ),
      ),
    );
  }
}

class _HintBanner extends StatelessWidget {
  const _HintBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: palette.ink.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: palette.cream,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    final button = IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: palette.ink),
      style: IconButton.styleFrom(
        backgroundColor: palette.cream,
        minimumSize: const Size(40, 40),
        side: BorderSide(color: palette.outline, width: 2),
      ),
      tooltip: tooltip,
    );
    return button;
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final int value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
      fontSize: bold ? 17 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value.toString(), style: style),
        ],
      ),
    );
  }
}
