import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_state.dart';

/// Logical design height of the game world. Width follows the device aspect.
const double kLevelHeight = 720;

/// Y coordinate of the top surface of the standard ground.
const double kGroundTop = 580;

enum PlatformStyle { grass, stone, wood, moonstone, crystal }

/// Every enemy archetype in the game. Each one moves and looks different so a
/// level can mix walkers, hoppers, flyers and drifters.
enum EnemyKind { mushroom, beetle, slime, hedgehog, eagle, bat, wasp, ghost }

enum CollectibleKind { carrot, star, crystal }

enum HazardKind { thorns, spikes, moonShards }

enum PowerUpKind { speed, shield, magnet }

enum MoveAxis { horizontal, vertical }

/// Collision box of each enemy, shared by the level builder and the component
/// so spawn heights line up exactly with the drawn sprite.
Size enemySizeFor(EnemyKind kind) => switch (kind) {
      EnemyKind.mushroom => const Size(48, 54),
      EnemyKind.beetle => const Size(52, 36),
      EnemyKind.slime => const Size(44, 34),
      EnemyKind.hedgehog => const Size(48, 38),
      EnemyKind.eagle => const Size(58, 40),
      EnemyKind.bat => const Size(44, 34),
      EnemyKind.wasp => const Size(46, 30),
      EnemyKind.ghost => const Size(50, 56),
    };

@immutable
class SolidSpec {
  const SolidSpec(
    this.x,
    this.y,
    this.w,
    this.h,
    this.style, {
    this.oneWay = false,
    this.crate = false,
  });

  final double x;
  final double y;
  final double w;
  final double h;
  final PlatformStyle style;
  final bool oneWay;
  final bool crate;
}

@immutable
class MoverSpec {
  const MoverSpec(
    this.x,
    this.y,
    this.w,
    this.h, {
    this.axis = MoveAxis.horizontal,
    this.range = 80,
    this.speed = 55,
  });

  final double x;
  final double y;
  final double w;
  final double h;
  final MoveAxis axis;
  final double range;
  final double speed;
}

@immutable
class EnemySpec {
  const EnemySpec(this.x, this.y, this.minX, this.maxX, this.kind);

  final double x;
  final double y;
  final double minX;
  final double maxX;
  final EnemyKind kind;
}

@immutable
class CollectibleSpec {
  const CollectibleSpec(this.x, this.y, this.kind);

  final double x;
  final double y;
  final CollectibleKind kind;
}

@immutable
class HazardSpec {
  const HazardSpec(this.x, this.y, this.w, this.h, this.kind);

  final double x;
  final double y;
  final double w;
  final double h;
  final HazardKind kind;
}

@immutable
class PowerUpSpec {
  const PowerUpSpec(this.x, this.y, this.kind);

  final double x;
  final double y;
  final PowerUpKind kind;
}

@immutable
class CheckpointSpec {
  const CheckpointSpec(this.x, this.y);

  final double x;
  final double y;
}

@immutable
class LevelTheme {
  const LevelTheme({
    required this.skyTop,
    required this.skyBottom,
    required this.hillFar,
    required this.hillNear,
    required this.platform,
    required this.accent,
    this.starry = false,
  });

  final Color skyTop;
  final Color skyBottom;
  final Color hillFar;
  final Color hillNear;
  final Color platform;
  final Color accent;
  final bool starry;

  static const LevelTheme mistyForest = LevelTheme(
    skyTop: Color(0xFFBFE3D6),
    skyBottom: Color(0xFFF3F7DC),
    hillFar: Color(0xFFA8CDB4),
    hillNear: Color(0xFF4F9169),
    platform: Color(0xFF6FBF73),
    accent: Color(0xFF2C6E54),
  );

  static const LevelTheme sunsetHills = LevelTheme(
    skyTop: Color(0xFF6D5A9C),
    skyBottom: Color(0xFFF5A15C),
    hillFar: Color(0xFF9B6C93),
    hillNear: Color(0xFF6C4A63),
    platform: Color(0xFFC98A4B),
    accent: Color(0xFFE7A93C),
  );

  static const LevelTheme frostHollow = LevelTheme(
    skyTop: Color(0xFF9CD3E6),
    skyBottom: Color(0xFFF2FBFD),
    hillFar: Color(0xFFC3E4EF),
    hillNear: Color(0xFF6EA7BF),
    platform: Color(0xFFD7F1FA),
    accent: Color(0xFF3E93B8),
  );

  static const LevelTheme moonValley = LevelTheme(
    skyTop: Color(0xFF101C33),
    skyBottom: Color(0xFF35406B),
    hillFar: Color(0xFF2A3559),
    hillNear: Color(0xFF1B2440),
    platform: Color(0xFF7FC8F8),
    accent: Color(0xFF9FD8FF),
    starry: true,
  );

  static const LevelTheme starNest = LevelTheme(
    skyTop: Color(0xFF2B1B3D),
    skyBottom: Color(0xFF5B3A6E),
    hillFar: Color(0xFF3D2A54),
    hillNear: Color(0xFF2A1D3C),
    platform: Color(0xFFE7A93C),
    accent: Color(0xFFFFD166),
    starry: true,
  );
}

@immutable
class LevelData {
  const LevelData({
    required this.index,
    required this.width,
    required this.theme,
    required this.start,
    required this.parSeconds,
    required this.requiredCarrots,
    required this.allowDoubleJump,
    required this.allowDash,
    required this.solids,
    required this.movers,
    required this.enemies,
    required this.collectibles,
    required this.hazards,
    required this.powerUps,
    required this.checkpoints,
    required this.goal,
  });

  final int index;
  final double width;
  final LevelTheme theme;
  final Offset start;
  final double parSeconds;
  final int requiredCarrots;
  final bool allowDoubleJump;
  final bool allowDash;
  final List<SolidSpec> solids;
  final List<MoverSpec> movers;
  final List<EnemySpec> enemies;
  final List<CollectibleSpec> collectibles;
  final List<HazardSpec> hazards;
  final List<PowerUpSpec> powerUps;
  final List<CheckpointSpec> checkpoints;
  final Offset goal;

  int get totalCarrots => collectibles
      .where((c) => c.kind == CollectibleKind.carrot)
      .length;

  int get totalStars => collectibles
      .where((c) => c.kind == CollectibleKind.star)
      .length;

  int get totalCrystals => collectibles
      .where((c) => c.kind == CollectibleKind.crystal)
      .length;

  /// Star 2 needs 60% of the carrots, star 3 needs 90%.
  int get carrotsForTwoStars => (totalCarrots * 0.6).ceil();

  int get carrotsForThreeStars => (totalCarrots * 0.9).ceil();
}

class _LevelBuilder {
  _LevelBuilder({
    required this.index,
    required this.width,
    required this.theme,
    required this.startX,
    required this.parSeconds,
    this.allowDoubleJump = false,
    this.allowDash = false,
  });

  final int index;
  final double width;
  final LevelTheme theme;
  final double startX;
  final double parSeconds;
  final bool allowDoubleJump;
  final bool allowDash;

  final List<SolidSpec> _solids = [];
  final List<MoverSpec> _movers = [];
  final List<EnemySpec> _enemies = [];
  final List<CollectibleSpec> _collectibles = [];
  final List<HazardSpec> _hazards = [];
  final List<PowerUpSpec> _powerUps = [];
  final List<CheckpointSpec> _checkpoints = [];
  double _goalX = 0;
  double _goalFloor = kGroundTop;

  void ground(
    double x,
    double w, {
    double top = kGroundTop,
    PlatformStyle style = PlatformStyle.grass,
  }) {
    _solids.add(
      SolidSpec(x, top, w, kLevelHeight - top + 80, style),
    );
  }

  void block(
    double x,
    double topY,
    double w, {
    double h = 26,
    PlatformStyle style = PlatformStyle.grass,
  }) {
    _solids.add(SolidSpec(x, topY, w, h, style));
  }

  void oneWay(double x, double topY, double w,
      {PlatformStyle style = PlatformStyle.wood}) {
    _solids.add(SolidSpec(x, topY, w, 16, style, oneWay: true));
  }

  void crate(double x, double floorTop) {
    _solids.add(SolidSpec(x, floorTop - 46, 46, 46, PlatformStyle.wood,
        crate: true));
  }

  void mover(
    double x,
    double y,
    double w, {
    double h = 20,
    MoveAxis axis = MoveAxis.horizontal,
    double range = 80,
    double speed = 55,
  }) {
    _movers.add(
      MoverSpec(x, y, w, h, axis: axis, range: range, speed: speed),
    );
  }

  void spikes(double x, double floorTop, double w) {
    _hazards.add(HazardSpec(x, floorTop - 26, w, 26, HazardKind.spikes));
  }

  void thorns(double x, double topY, double w) {
    _hazards.add(HazardSpec(x, topY - 24, w, 24, HazardKind.thorns));
  }

  /// A ground enemy whose feet rest on [floorTop].
  void enemyOn(
    EnemyKind kind,
    double x,
    double floorTop,
    double minX,
    double maxX,
  ) {
    _enemies.add(
      EnemySpec(x, floorTop - enemySizeFor(kind).height, minX, maxX, kind),
    );
  }

  /// A flying enemy patrolling at a fixed altitude.
  void flyer(
    EnemyKind kind,
    double x,
    double y,
    double minX,
    double maxX,
  ) {
    _enemies.add(EnemySpec(x, y, minX, maxX, kind));
  }

  void carrots(double x, double floorTop, int count, {double step = 62}) {
    for (var i = 0; i < count; i++) {
      _collectibles.add(
        CollectibleSpec(
          x + i * step,
          floorTop - 42,
          CollectibleKind.carrot,
        ),
      );
    }
  }

  void star(double x, double floorTop) {
    _collectibles.add(CollectibleSpec(x, floorTop - 42, CollectibleKind.star));
  }

  void crystal(double x, double floorTop) {
    _collectibles.add(
      CollectibleSpec(x, floorTop - 42, CollectibleKind.crystal),
    );
  }

  void checkpoint(double x, double floorTop) {
    _checkpoints.add(CheckpointSpec(x, floorTop - 96));
  }

  void powerUp(double x, double floorTop, PowerUpKind kind) {
    _powerUps.add(PowerUpSpec(x, floorTop - 44, kind));
  }

  void goal(double x, {double floorTop = kGroundTop}) {
    _goalX = x;
    _goalFloor = floorTop;
  }

  LevelData build() {
    final carrotCount =
        _collectibles.where((c) => c.kind == CollectibleKind.carrot).length;
    return LevelData(
      index: index,
      width: width,
      theme: theme,
      start: Offset(startX, kGroundTop - 56),
      parSeconds: parSeconds,
      requiredCarrots: math.max(6, (carrotCount * 0.5).ceil()),
      allowDoubleJump: allowDoubleJump,
      allowDash: allowDash,
      solids: List.unmodifiable(_solids),
      movers: List.unmodifiable(_movers),
      enemies: List.unmodifiable(_enemies),
      collectibles: List.unmodifiable(_collectibles),
      hazards: List.unmodifiable(_hazards),
      powerUps: List.unmodifiable(_powerUps),
      checkpoints: List.unmodifiable(_checkpoints),
      goal: Offset(_goalX, _goalFloor - 150),
    );
  }
}

/// A stretch of walkable ground between two pits.
class _Segment {
  const _Segment(this.start, this.end);

  final double start;
  final double end;
}

const List<LevelTheme> _worldThemes = <LevelTheme>[
  LevelTheme.mistyForest,
  LevelTheme.sunsetHills,
  LevelTheme.frostHollow,
  LevelTheme.moonValley,
  LevelTheme.starNest,
];

const List<PlatformStyle> _groundStyles = <PlatformStyle>[
  PlatformStyle.grass,
  PlatformStyle.grass,
  PlatformStyle.crystal,
  PlatformStyle.moonstone,
  PlatformStyle.crystal,
];

const List<PlatformStyle> _blockStyles = <PlatformStyle>[
  PlatformStyle.grass,
  PlatformStyle.stone,
  PlatformStyle.crystal,
  PlatformStyle.moonstone,
  PlatformStyle.crystal,
];

const List<Color> _worldAccents = <Color>[
  Color(0xFF2C6E54),
  Color(0xFF8C5A3C),
  Color(0xFF3E93B8),
  Color(0xFF35406B),
  Color(0xFF6B4E8C),
];

/// Walkers that can appear on the ground for a given level index. Later worlds
/// introduce the faster/armoured archetypes.
List<EnemyKind> _groundKindsFor(int index) {
  final kinds = <EnemyKind>[EnemyKind.mushroom];
  if (index >= 2) kinds.add(EnemyKind.slime);
  if (index >= 4) kinds.add(EnemyKind.beetle);
  if (index >= 12) kinds.add(EnemyKind.hedgehog);
  return kinds;
}

List<EnemyKind> _flyerKindsFor(int index) {
  final kinds = <EnemyKind>[EnemyKind.bat];
  if (index >= 5) kinds.add(EnemyKind.eagle);
  if (index >= 15) kinds.add(EnemyKind.wasp);
  if (index >= 25) kinds.add(EnemyKind.ghost);
  return kinds;
}

/// A stretch of ground a single patrol may use, already trimmed so its body
/// cannot overlap a hazard or the gate.
class _PatrolWindow {
  const _PatrolWindow(this.minX, this.maxX);

  final double minX;
  final double maxX;
}

_PatrolWindow _patrolWindow({
  required math.Random rng,
  required _Segment seg,
  required double width,
  required List<HazardSpec> hazards,
  required double maxRight,
}) {
  final minLeft = seg.start + 40;
  final safe = <_PatrolWindow>[];
  var cursor = minLeft;
  final blocked = hazards
      .where((h) => h.x + h.w > minLeft && h.x < maxRight)
      .toList()
    ..sort((a, b) => a.x.compareTo(b.x));
  for (final zone in blocked) {
    final edge = zone.x - 12;
    if (edge - cursor >= width + 24) {
      safe.add(_PatrolWindow(cursor, edge));
    }
    cursor = math.max(cursor, zone.x + zone.w + 12);
  }
  if (maxRight - cursor >= width + 24) {
    safe.add(_PatrolWindow(cursor, maxRight));
  }
  // Degenerate layouts (hazards covering the whole strip) fall back to the
  // full stretch rather than spawning a zero-width patrol.
  if (safe.isEmpty) return _PatrolWindow(minLeft, maxRight);
  return safe[rng.nextInt(safe.length)];
}

/// Builds one of the fifty challenges. The layout is generated from the level
/// index, so every play-through of a level is identical while the fifty levels
/// still differ in length, platform shapes, hazards and enemy rosters.
LevelData _generatedLevel(int index) {
  final world = index ~/ kLevelsPerWorld;
  final stage = index % kLevelsPerWorld;
  final theme = _worldThemes[world];
  final groundStyle = _groundStyles[world];
  final blockStyle = _blockStyles[world];
  final rng = math.Random(index * 7919 + 977);
  final difficulty = index / math.max(1, kLevelCount - 1);
  final width = 3200.0 + stage * 130 + world * 150;

  final b = _LevelBuilder(
    index: index,
    width: width,
    theme: theme,
    startX: 90,
    parSeconds: 85 + stage * 3.0 + world * 6,
    allowDoubleJump: index >= kLevelsPerWorld,
    allowDash: index >= kLevelsPerWorld * 2,
  );

  // Ground segments with jumpable pits between them.
  final segments = <_Segment>[];
  double cursor = 0;
  while (cursor < width - 520) {
    final span = 540.0 + rng.nextInt(470);
    final end = math.min(cursor + span, width - 200);
    b.ground(cursor, end - cursor, style: groundStyle);
    segments.add(_Segment(cursor, end));
    final gap = 110.0 + rng.nextInt(50) + difficulty * 25;
    cursor = end + gap;
  }

  for (var s = 0; s < segments.length; s++) {
    final seg = segments[s];
    final room = seg.end - seg.start;

    // Calm starting strip: a couple of carrots and one easy plank.
    if (s == 0) {
      b.carrots(seg.start + 160, kGroundTop, 4);
      if (room > 620) {
        b.oneWay(seg.start + 380, 430, 130);
        b.carrots(seg.start + 400, 430, 2);
        b.star(seg.start + 500, 430);
      }
      // A first critter in the opening strip: without it the first screen of
      // every level looks empty until the player walks half a screen.
      if (index >= 1 && room > 560) {
        final kind = _groundKindsFor(index).first;
        b.enemyOn(
          kind,
          seg.start + 470,
          kGroundTop,
          seg.start + 330,
          seg.end - 40,
        );
      }
      continue;
    }

    // Assist over the pit that leads into this segment.
    final gapStart = segments[s - 1].end;
    final gapWidth = seg.start - gapStart;
    if (gapWidth > 100) {
      if (s.isEven) {
        b.mover(
          gapStart + gapWidth / 2 - 55,
          500,
          110,
          axis: MoveAxis.vertical,
          range: 60,
          speed: 55,
        );
      }
      b.carrots(gapStart + gapWidth / 2 - 30, 470, 2);
    }

    // A little staircase of platforms, sometimes guarded.
    if (room > 560) {
      var px = seg.start + 130 + rng.nextInt(70);
      var top = 470.0;
      final count = 2 + rng.nextInt(2);
      for (var i = 0; i < count; i++) {
        if (px + 150 > seg.end - 70) break;
        b.block(px, top, 130, style: blockStyle);
        b.carrots(px + 24, top, 2);
        if (rng.nextDouble() < 0.4) b.star(px + 78, top);
        if (i == 0 && rng.nextDouble() < 0.35) {
          final kind = _groundKindsFor(index)[
              rng.nextInt(_groundKindsFor(index).length)];
          b.enemyOn(kind, px + 14, top, px, px + 130);
        }
        top -= 82;
        px += 158 + rng.nextInt(50);
      }
    }

    // Optional one-way plank that rewards a small detour. It sits at the same
    // 150px rise as the other planks: a 180px rise is inside the 193px jump
    // apex but leaves no room for an early button release.
    if (room > 500 && rng.nextDouble() < 0.5) {
      final plankX = seg.start + room * 0.58;
      b.oneWay(plankX, 430, 120);
      b.carrots(plankX + 18, 430, 2);
      if (rng.nextDouble() < 0.3) b.crystal(plankX + 84, 430);
    }

    // Ground loot.
    b.carrots(seg.start + 60, kGroundTop, 2 + rng.nextInt(3), step: 60);

    // Crates block the path or hide a shortcut.
    if (rng.nextDouble() < 0.45) {
      b.crate(seg.start + room * 0.68, kGroundTop);
    }

    // Hazards get more common as the adventure goes on.
    if (rng.nextDouble() < 0.35 + difficulty * 0.35) {
      b.spikes(seg.start + room * 0.48, kGroundTop, 90);
    }
    if (room > 600 && rng.nextDouble() < 0.2 + difficulty * 0.2) {
      // Thorns are a ground hazard; floating them at y=470 left a sawtooth
      // strip hanging in mid-air with nothing underneath it.
      b.thorns(seg.start + room * 0.3, kGroundTop, 90);
    }

    // Ground patrols. Each walker gets a stretch of ground that avoids the
    // hazard strips in this segment and the gate approach, so it never walks
    // through a sawtooth or parks on top of the exit.
    final kinds = _groundKindsFor(index);
    final walkers = 1 + (difficulty * 2).floor() + (s.isEven ? 1 : 0);
    for (var i = 0; i < walkers; i++) {
      final kind = kinds[rng.nextInt(kinds.length)];
      final width = enemySizeFor(kind).width;
      final window = _patrolWindow(
        rng: rng,
        seg: seg,
        width: width,
        hazards: b._hazards,
        maxRight: s == segments.length - 1 ? b._goalX - 80 : seg.end - 40,
      );
      final span = math.max(1.0, window.maxX - window.minX - width);
      b.enemyOn(
        kind,
        window.minX + rng.nextDouble() * span,
        kGroundTop,
        window.minX,
        window.maxX,
      );
    }

    // A flyer over the middle of the segment.
    if (index >= 3 && rng.nextDouble() < 0.55 + difficulty * 0.2) {
      final flyers = _flyerKindsFor(index);
      final kind = flyers[rng.nextInt(flyers.length)];
      b.flyer(
        kind,
        seg.start + room * 0.3,
        160.0 + rng.nextInt(70),
        seg.start + 20,
        seg.end - 20,
      );
    }

    // Checkpoints keep long levels fair.
    if (s == 2 || s == segments.length * 2 ~/ 3) {
      b.checkpoint(seg.start + 70, kGroundTop);
    }

    // One guaranteed power-up early, one near the end.
    if (s == 1 || s == segments.length - 2) {
      b.powerUp(
        seg.start + 150,
        kGroundTop,
        PowerUpKind.values[rng.nextInt(PowerUpKind.values.length)],
      );
    }

    if (rng.nextDouble() < 0.4) {
      b.crystal(seg.start + room * 0.42, kGroundTop);
    }
  }

  // Safety net for very short layouts.
  if (b._checkpoints.isEmpty) {
    b.checkpoint(segments[segments.length ~/ 2].start + 80, kGroundTop);
  }
  if (b._enemies.isEmpty) {
    b.enemyOn(
      EnemyKind.mushroom,
      segments[1].start + 120,
      kGroundTop,
      segments[1].start + 40,
      segments[1].end - 40,
    );
  }

  b.goal(segments.last.end - 110);
  return b.build();
}

class Levels {
  const Levels._();

  static final List<LevelData> all = List<LevelData>.generate(
    kLevelCount,
    _generatedLevel,
    growable: false,
  );

  static LevelData byIndex(int index) =>
      all[index.clamp(0, all.length - 1)];

  /// Which of the five worlds a level belongs to.
  static int worldFor(int index) => index ~/ kLevelsPerWorld;

  /// Position of the level inside its world, from 0 to 9.
  static int stageFor(int index) => index % kLevelsPerWorld;

  static String titleFor(int index) => switch (worldFor(index)) {
        0 => 'Misty Forest',
        1 => 'Sunset Hills',
        2 => 'Frost Hollow',
        3 => 'Moon Valley',
        _ => 'Star Nest',
      };

  static Color accentFor(int index) =>
      _worldAccents[worldFor(index).clamp(0, _worldAccents.length - 1).toInt()];
}
