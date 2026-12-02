import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/feedback.dart';
import '../core/palette.dart';
import 'components/collectibles.dart';
import 'components/enemies.dart';
import 'components/player.dart';
import 'components/props.dart';
import 'level.dart';

enum GameStatus { playing, paused, completed, gameOver }

/// Short status messages the HUD translates into the active language.
enum HintTag { speed, shield, magnet, checkpoint, gate, crystal }

/// Score breakdown shown on the level-complete screen.
@immutable
class LevelResult {
  const LevelResult({
    required this.levelIndex,
    required this.score,
    required this.stars,
    required this.collectScore,
    required this.enemyScore,
    required this.comboScore,
    required this.timeBonus,
    required this.carrots,
    required this.totalCarrots,
    required this.starsCollected,
    required this.crystals,
    required this.seconds,
  });

  final int levelIndex;
  final int score;
  final int stars;
  final int collectScore;
  final int enemyScore;
  final int comboScore;
  final int timeBonus;
  final int carrots;
  final int totalCarrots;
  final int starsCollected;
  final int crystals;
  final double seconds;

  Duration get duration => Duration(milliseconds: (seconds * 1000).round());
}

/// Snapshot of everything the Flutter HUD needs, published only when it
/// actually changes so the widget layer does not rebuild every frame.
@immutable
class HudSnapshot {
  const HudSnapshot({
    required this.status,
    required this.hearts,
    required this.carrots,
    required this.totalCarrots,
    required this.starsCollected,
    required this.crystals,
    required this.score,
    required this.elapsedSeconds,
    required this.requiredCarrots,
    required this.gateUnlocked,
    required this.combo,
    required this.hint,
    required this.speedActive,
    required this.shieldActive,
    required this.magnetActive,
    required this.allowDash,
    required this.dashReady,
  });

  final GameStatus status;
  final int hearts;
  final int carrots;
  final int totalCarrots;
  final int starsCollected;
  final int crystals;
  final int score;
  final int elapsedSeconds;
  final int requiredCarrots;
  final bool gateUnlocked;
  final int combo;
  final HintTag? hint;
  final bool speedActive;
  final bool shieldActive;
  final bool magnetActive;
  final bool allowDash;
  final bool dashReady;

  @override
  bool operator ==(Object other) =>
      other is HudSnapshot &&
      other.status == status &&
      other.hearts == hearts &&
      other.carrots == carrots &&
      other.totalCarrots == totalCarrots &&
      other.starsCollected == starsCollected &&
      other.crystals == crystals &&
      other.score == score &&
      other.elapsedSeconds == elapsedSeconds &&
      other.requiredCarrots == requiredCarrots &&
      other.gateUnlocked == gateUnlocked &&
      other.combo == combo &&
      other.hint == hint &&
      other.speedActive == speedActive &&
      other.shieldActive == shieldActive &&
      other.magnetActive == magnetActive &&
      other.allowDash == allowDash &&
      other.dashReady == dashReady;

  @override
  int get hashCode => Object.hash(status, hearts, carrots, score,
      elapsedSeconds, combo, hint, gateUnlocked);
}

class RabbitGame extends FlameGame {
  RabbitGame({
    required this.levelIndex,
    required this.state,
    required this.feedback,
    required this.onCompleted,
    required this.onExitToMenu,
    required this.onNextLevel,
  })  : level = Levels.byIndex(levelIndex),
        palette = CozyPalette.of(state.highContrast);

  final int levelIndex;
  final LevelData level;
  final AppState state;
  final GameFeedback feedback;
  final CozyPalette palette;
  final void Function(LevelResult result) onCompleted;
  final void Function() onExitToMenu;
  final void Function() onNextLevel;

  final PositionComponent worldRoot = PositionComponent();
  final List<SolidBody> solids = <SolidBody>[];
  final List<Enemy> enemies = <Enemy>[];
  final List<Collectible> collectibles = <Collectible>[];
  final List<Hazard> hazards = <Hazard>[];
  final List<PowerUp> powerUps = <PowerUp>[];
  final List<Checkpoint> checkpoints = <Checkpoint>[];

  late final GameLook look = GameLook(palette: palette, theme: level.theme);
  late Player player;
  late GoalGate gate;
  late Vector2 respawnPoint;

  late final ValueNotifier<HudSnapshot> hud =
      ValueNotifier<HudSnapshot>(_snapshot());

  GameStatus status = GameStatus.playing;
  LevelResult? lastResult;

  int hearts = 3;
  int carrots = 0;
  int starsCollected = 0;
  int crystals = 0;
  int enemiesDefeated = 0;
  int comboCount = 0;
  double comboTimer = 0;
  int comboBonusTotal = 0;
  double elapsed = 0;
  HintTag? hint;
  double hintTimer = 0;

  double _scale = 1;
  double _viewWidth = 1280;
  double _cameraX = 0;
  final Vector2 _canvasSize = Vector2.zero();
  bool _ready = false;

  /// Never show fewer world units than this horizontally, so portrait phones
  /// still see far enough ahead to plan a jump.
  static const double kMinViewWidth = 420;
  final List<Offset> _skyStars = <Offset>[];

  int get collectScore => carrots * 100 + starsCollected * 50 + crystals * 200;
  int get enemyScore => enemiesDefeated * 100;
  int get comboScore => comboBonusTotal;
  int get timeBonus =>
      status == GameStatus.completed
          ? math.max(0, (level.parSeconds - elapsed).round()) * 15
          : 0;
  int get score => collectScore + enemyScore + comboScore + timeBonus;

  bool get gateUnlocked => carrots >= level.requiredCarrots;

  int get earnedStars {
    if (carrots >= level.carrotsForThreeStars) return 3;
    if (carrots >= level.carrotsForTwoStars) return 2;
    return 1;
  }

  @override
  Future<void> onLoad() async {
    add(worldRoot);
    final random = math.Random(1000 + levelIndex);
    for (var i = 0; i < 70; i++) {
      _skyStars.add(Offset(
        random.nextDouble(),
        random.nextDouble() * 0.62,
      ));
    }
    _spawnWorld();
    _ready = true;
    _cameraX = _cameraTarget();
    _applyCamera();
    _publish();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.y <= 0) return;
    _canvasSize.setValues(size.x, size.y);
    _scale = math.min(size.y / kLevelHeight, size.x / kMinViewWidth);
    if (_scale <= 0) _scale = 1;
    _viewWidth = size.x / _scale;
    worldRoot.scale = Vector2.all(_scale);
    // `onGameResize` can run before `onLoad`, when no player exists yet.
    if (!_ready) return;
    _cameraX = _cameraTarget();
    _applyCamera();
  }

  /// Positions the world so the level always sits on the bottom edge, whether
  /// the viewport is wide (landscape) or tall and zoomed out (portrait).
  void _applyCamera() {
    final y = _canvasSize.y - kLevelHeight * _scale;
    worldRoot.position = Vector2(-_cameraX * _scale, y);
  }

  void _spawnWorld() {
    solids.clear();
    enemies.clear();
    collectibles.clear();
    hazards.clear();
    powerUps.clear();
    checkpoints.clear();

    for (final spec in level.solids) {
      final SolidBody body =
          spec.crate ? Crate(spec, look) : Platform(spec, look);
      solids.add(body);
      worldRoot.add(body);
    }
    for (final spec in level.movers) {
      final platform = MovingPlatform(spec, look);
      solids.add(platform);
      worldRoot.add(platform);
    }
    for (final spec in level.hazards) {
      final hazard = Hazard(spec, look);
      hazards.add(hazard);
      worldRoot.add(hazard);
    }
    for (final spec in level.collectibles) {
      final item = Collectible(spec, look);
      collectibles.add(item);
      worldRoot.add(item);
    }
    for (final spec in level.powerUps) {
      final item = PowerUp(spec, spec.kind, look);
      powerUps.add(item);
      worldRoot.add(item);
    }
    for (final spec in level.checkpoints) {
      final checkpoint = Checkpoint(spec, look);
      checkpoints.add(checkpoint);
      worldRoot.add(checkpoint);
    }
    for (final spec in level.enemies) {
      final enemy = Enemy(spec, look);
      enemies.add(enemy);
      worldRoot.add(enemy);
    }

    gate = GoalGate(Vector2(level.goal.dx, level.goal.dy), look);
    worldRoot.add(gate);

    respawnPoint = Vector2(level.start.dx, level.start.dy);
    player = Player(
      position: Vector2(level.start.dx, level.start.dy),
      game: this,
      look: look,
      allowDoubleJump: level.allowDoubleJump,
      allowDash: level.allowDash,
    );
    worldRoot.add(player);
  }

  void _resetRunState() {
    status = GameStatus.playing;
    lastResult = null;
    hearts = 3;
    carrots = 0;
    starsCollected = 0;
    crystals = 0;
    enemiesDefeated = 0;
    comboCount = 0;
    comboTimer = 0;
    comboBonusTotal = 0;
    elapsed = 0;
    hint = null;
    hintTimer = 0;
    _cameraX = 0;
    player.resetTimers();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_ready || status != GameStatus.playing) return;

    elapsed += dt;

    if (comboTimer > 0) {
      comboTimer -= dt;
      if (comboTimer <= 0) comboCount = 0;
    }
    if (hintTimer > 0) {
      hintTimer -= dt;
      if (hintTimer <= 0) hint = null;
    }

    _updateCamera(dt);
    _handleInteractions(dt);
    gate.unlocked = gateUnlocked;
    _publish();
  }

  double _cameraTarget() {
    final maxScroll = math.max(0.0, level.width - _viewWidth);
    return (player.position.x - _viewWidth * 0.42).clamp(0.0, maxScroll);
  }

  void _updateCamera(double dt) {
    final target = _cameraTarget();
    if (state.reduceMotion) {
      _cameraX = target;
    } else {
      _cameraX += (target - _cameraX) * math.min(1, dt * 6);
    }
    _applyCamera();
  }

  void _handleInteractions(double dt) {
    final playerRect = player.rect;
    final playerCenter = player.centerPoint;

    for (final item in List<Collectible>.of(collectibles)) {
      if (item.collected) continue;
      if (player.magnetActive) {
        final delta = playerCenter - item.position.toOffset();
        final distance = delta.distance;
        if (distance < 220 && distance > 1) {
          item.attracted = true;
          item.position.x += delta.dx / distance * 260 * dt;
          item.position.y += delta.dy / distance * 260 * dt;
        }
      }
      if (item.hitRect.overlaps(playerRect)) {
        _collectItem(item);
      }
    }

    for (final item in List<PowerUp>.of(powerUps)) {
      if (item.taken) continue;
      if (item.hitRect.overlaps(playerRect)) {
        item.taken = true;
        powerUps.remove(item);
        worldRoot.remove(item);
        player.applyPowerUp(item.kind);
        setHint(switch (item.kind) {
          PowerUpKind.speed => HintTag.speed,
          PowerUpKind.shield => HintTag.shield,
          PowerUpKind.magnet => HintTag.magnet,
        });
      }
    }

    for (final enemy in List<Enemy>.of(enemies)) {
      if (!enemy.alive) continue;
      if (!enemy.rect.overlaps(playerRect)) continue;
      final stomped =
          player.velocity.y > 40 && playerRect.bottom <= enemy.rect.top + 24;
      if (stomped) {
        _defeatEnemy(enemy);
      } else {
        damage();
        break;
      }
    }

    for (final crate in List<SolidBody>.of(solids)) {
      if (!crate.crate) continue;
      if (player.isDashing && crate.rect.overlaps(playerRect)) {
        _breakCrate(crate);
      }
    }

    if (!player.isInvincible) {
      for (final hazard in hazards) {
        if (hazard.rect.overlaps(playerRect)) {
          _respawnAfterHit();
          break;
        }
      }
    }

    for (final checkpoint in checkpoints) {
      if (checkpoint.reached) continue;
      if (checkpoint.rect.overlaps(playerRect)) {
        checkpoint.activate();
        respawnPoint = Vector2(checkpoint.position.x, checkpoint.position.y);
        feedback.checkpoint();
        setHint(HintTag.checkpoint);
      }
    }

    if (gate.rect.overlaps(playerRect)) {
      if (gateUnlocked) {
        _completeLevel();
      } else {
        setHint(HintTag.gate);
      }
    }

    if (player.position.y > kLevelHeight + 140) {
      _respawnAfterHit();
    }
  }

  void _collectItem(Collectible item) {
    if (item.collected) return;
    item.collected = true;
    collectibles.remove(item);
    worldRoot.remove(item);

    final base = switch (item.kind) {
      CollectibleKind.carrot => 100,
      CollectibleKind.star => 50,
      CollectibleKind.crystal => 200,
    };

    comboCount = math.min(comboCount + 1, 5);
    comboTimer = 2.4;
    final bonus = base * (comboCount - 1);
    comboBonusTotal += bonus;

    switch (item.kind) {
      case CollectibleKind.carrot:
        carrots++;
        feedback.collect();
      case CollectibleKind.star:
        starsCollected++;
        feedback.star();
      case CollectibleKind.crystal:
        crystals++;
        feedback.star();
    }

    if (item.kind == CollectibleKind.crystal) {
      setHint(HintTag.crystal);
    }
  }

  void _defeatEnemy(Enemy enemy) {
    enemy.alive = false;
    enemies.remove(enemy);
    worldRoot.remove(enemy);
    enemiesDefeated++;
    player.velocity.y = -520;
    player.jumpsUsed = 1;
    feedback.star();
  }

  void _breakCrate(SolidBody crate) {
    solids.remove(crate);
    worldRoot.remove(crate);
    feedback.dash();
  }

  void damage() {
    if (player.isInvincible) return;
    if (player.shieldActive) {
      player.consumeShield();
      player.startInvincible(1.2);
      feedback.shieldBreak();
      return;
    }
    hearts--;
    comboCount = 0;
    comboTimer = 0;
    if (hearts <= 0) {
      _gameOver();
      return;
    }
    feedback.hurt();
    player.startInvincible(1.6);
    player.knockBack();
    _publish();
  }

  void _respawnAfterHit() {
    hearts--;
    comboCount = 0;
    comboTimer = 0;
    if (hearts <= 0) {
      _gameOver();
      return;
    }
    feedback.hurt();
    player.respawnAt(respawnPoint);
    player.startInvincible(1.8);
    _cameraX = _cameraTarget();
    _applyCamera();
    _publish();
  }

  void _gameOver() {
    status = GameStatus.gameOver;
    feedback.gameOver();
    pauseEngine();
    _publish();
  }

  void _completeLevel() {
    if (status != GameStatus.playing) return;
    status = GameStatus.completed;
    final result = LevelResult(
      levelIndex: levelIndex,
      score: score,
      stars: earnedStars,
      collectScore: collectScore,
      enemyScore: enemyScore,
      comboScore: comboScore,
      timeBonus: math.max(0, (level.parSeconds - elapsed).round()) * 15,
      carrots: carrots,
      totalCarrots: level.totalCarrots,
      starsCollected: starsCollected,
      crystals: crystals,
      seconds: elapsed,
    );
    lastResult = result;
    feedback.complete();
    pauseEngine();
    _publish();
    onCompleted(result);
  }

  void setHint(HintTag? tag) {
    hint = tag;
    hintTimer = tag == null ? 0 : 2.4;
  }

  Future<void> restart() async {
    worldRoot.removeAll(worldRoot.children.toList());
    _resetRunState();
    _spawnWorld();
    gate.unlocked = false;
    resumeEngine();
    _cameraX = _cameraTarget();
    _applyCamera();
    _publish();
  }

  void togglePause() {
    if (status == GameStatus.playing) {
      status = GameStatus.paused;
      pauseEngine();
    } else if (status == GameStatus.paused) {
      status = GameStatus.playing;
      resumeEngine();
    }
    _publish();
  }

  void pauseGame() {
    if (status != GameStatus.playing) return;
    status = GameStatus.paused;
    pauseEngine();
    _publish();
  }

  // ---- input API (touch + keyboard) ----
  void setMoveAxis(double axis) {
    if (status != GameStatus.playing) return;
    player.setAxis(axis);
  }

  void jumpPressed() {
    if (status != GameStatus.playing) return;
    player.requestJump();
  }

  void jumpReleased() {
    if (status != GameStatus.playing) return;
    player.releaseJump();
  }

  void dashPressed() {
    if (status != GameStatus.playing) return;
    player.requestDash();
  }

  void _publish() {
    if (!_ready) return;
    final snapshot = _snapshot();
    if (snapshot != hud.value) {
      hud.value = snapshot;
    }
  }

  HudSnapshot _snapshot() => HudSnapshot(
        status: status,
        hearts: hearts,
        carrots: carrots,
        totalCarrots: level.totalCarrots,
        starsCollected: starsCollected,
        crystals: crystals,
        score: score,
        elapsedSeconds: elapsed.floor(),
        requiredCarrots: level.requiredCarrots,
        gateUnlocked: carrots >= level.requiredCarrots,
        combo: comboCount,
        hint: hint,
        speedActive: _ready ? player.speedActive : false,
        shieldActive: _ready ? player.shieldActive : false,
        magnetActive: _ready ? player.magnetActive : false,
        allowDash: level.allowDash,
        dashReady: _ready ? player.canDashAgain : false,
      );

  // ---- background rendering ----
  @override
  void render(Canvas canvas) {
    _renderSky(canvas);
    super.render(canvas);
  }

  void _renderSky(Canvas canvas) {
    if (size.x <= 0 || size.y <= 0) return;
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [level.theme.skyTop, level.theme.skyBottom],
        ).createShader(rect),
    );

    if (level.theme.starry) {
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
      for (var i = 0; i < _skyStars.length; i++) {
        final star = _skyStars[i];
        final twinkle =
            0.55 + 0.45 * math.sin(elapsed * 1.6 + i * 1.7);
        starPaint.color = Colors.white.withValues(alpha: twinkle * 0.9);
        canvas.drawCircle(
          Offset(star.dx * size.x, star.dy * size.y),
          i % 5 == 0 ? 2.2 : 1.3,
          starPaint,
        );
      }
      // Crescent moon, cut with a real path difference so the sky gradient
      // shows through instead of a hard sky-coloured disc.
      final moonCenter = Offset(size.x * 0.82, size.y * 0.17);
      final moonRadius = size.y * 0.075;
      final crescent = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moonCenter, radius: moonRadius)),
        Path()
          ..addOval(
            Rect.fromCircle(
              center: moonCenter.translate(
                moonRadius * 0.55,
                -moonRadius * 0.35,
              ),
              radius: moonRadius * 0.94,
            ),
          ),
      );
      canvas.drawPath(crescent, Paint()..color = const Color(0xFFFFF3D0));
      canvas.drawPath(
        crescent,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    } else {
      // Sun glow.
      canvas.drawCircle(
        Offset(size.x * 0.84, size.y * 0.18),
        size.y * 0.09,
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
      canvas.drawCircle(
        Offset(size.x * 0.84, size.y * 0.18),
        size.y * 0.055,
        Paint()..color = const Color(0xFFFFF0C4),
      );
    }

    _renderClouds(canvas);

    _renderHills(
      canvas,
      parallax: 0.18,
      color: level.theme.hillFar,
      baseline: 0.66,
      amplitude: 34,
      wavelength: 420,
    );
    _renderHills(
      canvas,
      parallax: 0.42,
      color: level.theme.hillNear,
      baseline: 0.82,
      amplitude: 46,
      wavelength: 300,
    );
  }

  /// Soft drifting clouds, drawn above the hills with a shallow parallax so
  /// the sky does not feel like an empty gradient.
  void _renderClouds(Canvas canvas) {
    final night = level.theme.starry;
    final puff = Paint()
      ..color = Colors.white.withValues(alpha: night ? 0.07 : 0.62);
    final shade = Paint()
      ..color = Colors.white.withValues(alpha: night ? 0.035 : 0.32);

    final span = size.x + 520;
    final shift = _cameraX * _scale * 0.06;
    for (var i = 0; i < 5; i++) {
      var x = (i * 297.0 - shift) % span;
      if (x < 0) x += span;
      final y = size.y * (0.12 + (i % 3) * 0.08);
      final radius = 62 * (0.72 + (i % 3) * 0.24);
      _cloud(canvas, Offset(x - 240, y), radius, puff, shade);
    }
  }

  void _cloud(Canvas canvas, Offset center, double r, Paint puff, Paint shade) {
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, r * 0.3),
        width: r * 2.45,
        height: r * 0.62,
      ),
      shade,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(-r * 0.62, r * 0.02),
        width: r * 1.25,
        height: r * 0.95,
      ),
      puff,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, -r * 0.22),
        width: r * 1.5,
        height: r * 1.2,
      ),
      puff,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(r * 0.72, r * 0.06),
        width: r * 1.15,
        height: r * 0.85,
      ),
      puff,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(0, r * 0.24),
          width: r * 2.35,
          height: r * 0.66,
        ),
        Radius.circular(r * 0.33),
      ),
      puff,
    );
  }

  void _renderHills(
    Canvas canvas, {
    required double parallax,
    required Color color,
    required double baseline,
    required double amplitude,
    required double wavelength,
  }) {
    final path = Path()..moveTo(0, size.y);
    final shift = _cameraX * _scale * parallax;
    for (double x = 0; x <= size.x + 20; x += 14) {
      final y = size.y * baseline -
          math.sin((x + shift) / wavelength * 2 * math.pi) * amplitude -
          math.sin((x + shift) / (wavelength * 0.45) * 2 * math.pi) *
              amplitude *
              0.35;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.x, size.y)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
}
