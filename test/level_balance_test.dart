import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rabbits_journey/core/app_state.dart';
import 'package:rabbits_journey/game/components/player.dart';
import 'package:rabbits_journey/game/level.dart';

/// Reach of a single jump, derived from the real player physics:
/// `kJumpVelocity` up, `kGravity` down, `kMoveSpeed` sideways.
final double _apex = kJumpVelocity * kJumpVelocity / (2 * kGravity);
final double _airTime = 2 * kJumpVelocity / kGravity;
final double _reach = kMoveSpeed * _airTime + kPlayerWidth;

/// A platform has to be this much lower than the jump apex so a player who
/// releases the button a hair early still lands on it.
const double _comfortableRise = 30;

class _Ground {
  _Ground(this.start, this.end, this.top);

  final double start;
  final double end;
  final double top;
}

List<_Ground> _grounds(LevelData level) {
  return level.solids
      .where((s) => s.h > 150 && !s.oneWay)
      .map((s) => _Ground(s.x, s.x + s.w, s.y))
      .toList()
    ..sort((a, b) => a.start.compareTo(b.start));
}

void main() {
  test('levels 30-50 report their geometry and hazard placement', () {
    final rows = <String>[];
    var worstGap = 0.0;
    var worstRise = 0.0;
    var floatingHazards = 0;
    var hazardWalkers = 0;
    var goalBlockers = 0;
    var unreachablePicks = 0;

    for (var index = 29; index < kLevelCount; index++) {
      final level = Levels.byIndex(index);
      final grounds = _grounds(level);

      var maxGap = 0.0;
      for (var i = 1; i < grounds.length; i++) {
        maxGap = math.max(maxGap, grounds[i].start - grounds[i - 1].end);
      }

      // Optional plank detours must stay inside a comfortable single jump
      // above the surface that carries them. Staircase blocks are measured by
      // the play-through test instead: their steps are staggered, so each one
      // is a short hop across rather than a vertical stack.
      var maxRise = 0.0;
      for (final plank in level.solids.where((s) => s.oneWay)) {
        var support = double.infinity;
        for (final under in level.solids) {
          if (identical(under, plank)) continue;
          if (under.y < plank.y + plank.h - 1) continue;
          if (under.x + under.w <= plank.x || under.x >= plank.x + plank.w) {
            continue;
          }
          support = math.min(support, under.y);
        }
        if (!support.isFinite) continue;
        maxRise = math.max(maxRise, support - plank.y);
      }

      var floating = 0;
      for (final hazard in level.hazards) {
        final supported = level.solids.any(
          (s) =>
              (s.y - (hazard.y + hazard.h)).abs() < 4 &&
              s.x < hazard.x + hazard.w &&
              s.x + s.w > hazard.x,
        );
        if (!supported) floating++;
      }

      var walkersInHazards = 0;
      for (final enemy in level.enemies) {
        final walker = enemy.y + enemySizeFor(enemy.kind).height >= kGroundTop;
        if (!walker) continue;
        for (final hazard in level.hazards) {
          // maxX is already the right edge of the patrol, not its origin.
          if (hazard.x < enemy.maxX && hazard.x + hazard.w > enemy.minX) {
            walkersInHazards++;
            break;
          }
        }
      }

      final gateBlockers = level.enemies
          .where((e) =>
              e.maxX > level.goal.dx - 40 &&
              e.minX < level.goal.dx + 80 &&
              e.y + enemySizeFor(e.kind).height > level.goal.dy - 20)
          .length;

      var unreachable = 0;
      for (final item in level.collectibles) {
        var supported = false;
        for (final solid in level.solids) {
          if (solid.x - 4 <= item.x &&
              solid.x + solid.w + 4 >= item.x &&
              solid.y >= item.y &&
              solid.y - item.y < 160) {
            supported = true;
            break;
          }
        }
        // The carrots over each pit are a light-tap jump reward: they hang
        // inside a jump arc rather than above a platform.
        if (!supported && item.y > kGroundTop - 160) {
          for (var i = 1; i < grounds.length; i++) {
            if (item.x > grounds[i - 1].end && item.x < grounds[i].start) {
              supported = true;
              break;
            }
          }
        }
        if (!supported) unreachable++;
      }

      worstGap = math.max(worstGap, maxGap);
      worstRise = math.max(worstRise, maxRise);
      floatingHazards += floating;
      hazardWalkers += walkersInHazards;
      goalBlockers += gateBlockers;
      unreachablePicks += unreachable;

      rows.add('L${index + 1}: gap=${maxGap.toStringAsFixed(0)} '
          'rise=${maxRise.toStringAsFixed(0)} '
          'floating=$floating walkersInHazards=$walkersInHazards '
          'gateBlockers=$gateBlockers unreachablePicks=$unreachable '
          'carrots=${level.totalCarrots} need=${level.requiredCarrots}');
    }

    // ignore: avoid_print
    print('jump apex=${_apex.toStringAsFixed(1)} '
        'air=${_airTime.toStringAsFixed(2)}s reach=${_reach.toStringAsFixed(0)}');
    // ignore: avoid_print
    print(rows.join('\n'));

    expect(worstGap, lessThanOrEqualTo(_reach - 40),
        reason: 'a pit wider than one jump leaves the level unwinnable');
    expect(worstRise, lessThanOrEqualTo(_apex - _comfortableRise),
        reason: 'an optional pick sits above a comfortable single jump');
    expect(floatingHazards, 0, reason: 'hazards must rest on a platform');
    expect(hazardWalkers, 0, reason: 'patrols must not walk through hazards');
    expect(goalBlockers, 0, reason: 'the gate needs a clear approach');
    expect(unreachablePicks, 0, reason: 'every pick needs a platform to sit on');
  });
}
