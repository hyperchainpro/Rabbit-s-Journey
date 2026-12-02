import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/palette.dart';
import '../level.dart';

/// Palette + level theme passed to every world component.
@immutable
class GameLook {
  const GameLook({required this.palette, required this.theme});

  final CozyPalette palette;
  final LevelTheme theme;
}

Rect rectOf(PositionComponent component) => Rect.fromLTWH(
      component.position.x,
      component.position.y,
      component.size.x,
      component.size.y,
    );

void drawPanel(
  Canvas canvas,
  Rect rect,
  Color fill,
  Color outline, {
  double radius = 8,
  double stroke = 2,
}) {
  final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
  canvas.drawRRect(rrect, Paint()..color = fill);
  canvas.drawRRect(
    rrect,
    Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke,
  );
}

Color _lighten(Color color, double amount) =>
    Color.lerp(color, Colors.white, amount) ?? color;

Color _darken(Color color, double amount) =>
    Color.lerp(color, Colors.black, amount) ?? color;

/// Anything the player can stand on. Collision is resolved manually by the
/// player using [rect], which keeps the physics deterministic and cheap.
abstract class SolidBody extends PositionComponent {
  SolidBody({
    required super.position,
    required super.size,
    required this.style,
    this.oneWay = false,
    this.crate = false,
  });

  final PlatformStyle style;
  final bool oneWay;
  final bool crate;

  Rect get rect => rectOf(this);

  /// Only moving platforms report a non-zero delta.
  Vector2 get delta => Vector2.zero();
}

class Platform extends SolidBody {
  Platform(SolidSpec spec, this.look)
      : super(
          position: Vector2(spec.x, spec.y),
          size: Vector2(spec.w, spec.h),
          style: spec.style,
          oneWay: spec.oneWay,
        );

  final GameLook look;

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final palette = look.palette;

    final (fill, edge) = switch (style) {
      PlatformStyle.grass => (
          look.theme.platform,
          _darken(look.theme.platform, 0.35),
        ),
      PlatformStyle.stone => (palette.stone, _darken(palette.stone, 0.4)),
      PlatformStyle.wood => (palette.wood, _darken(palette.wood, 0.4)),
      PlatformStyle.moonstone => (
          const Color(0xFF4B5C8A),
          const Color(0xFF23304F),
        ),
      PlatformStyle.crystal => (
          const Color(0xFF7FC8F8),
          const Color(0xFF2C5D7E),
        ),
    };

    if (oneWay) {
      // Thin plank with side brackets so it reads as passable.
      drawPanel(canvas, rect, fill, palette.outline,
          radius: 4, stroke: palette.borderWidth);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.x, 4),
        Paint()..color = _lighten(fill, 0.35),
      );
      final bracket = Paint()
        ..color = edge
        ..strokeWidth = 2;
      canvas.drawLine(Offset(4, size.y - 4), Offset(4, size.y - 10), bracket);
      canvas.drawLine(
          Offset(size.x - 4, size.y - 4), Offset(size.x - 4, size.y - 10), bracket);
      return;
    }

    drawPanel(canvas, rect, fill, palette.outline,
        radius: 8, stroke: palette.borderWidth);
    _decorate(canvas, rect, fill, palette);
  }

  /// Texture pass: grass blades and flowers on soil, grain on wood, cracks on
  /// stone, facets on crystal. Everything is clipped to the platform so detail
  /// never bleeds into the level.
  void _decorate(Canvas canvas, Rect rect, Color fill, CozyPalette palette) {
    if (rect.width <= 4 || rect.height <= 4) return;
    final capHeight = math.min(10.0, rect.height * 0.42);
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(rect.deflate(1), const Radius.circular(7)),
    );

    // Depth wash: lighter at the top, darker towards the ground.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _lighten(fill, 0.2),
            fill,
            _darken(fill, 0.08),
          ],
        ).createShader(rect),
    );

    switch (style) {
      case PlatformStyle.grass:
        // Soft meadow cap: a light band with a gently waving lower edge. The
        // old regular sawtooth read as a machined zipper on wide ground.
        final capBottom = rect.top + capHeight;
        final wave = Path()
          ..moveTo(rect.left, rect.top)
          ..lineTo(rect.left, capBottom);
        for (double x = rect.left; x <= rect.right; x += 4) {
          wave.lineTo(
            x,
            capBottom + math.sin((x - rect.left) / 23) * 1.8,
          );
        }
        wave
          ..lineTo(rect.right, rect.top)
          ..close();
        canvas.drawPath(wave, Paint()..color = _lighten(fill, 0.3));

        // Thin planks only get the flat cap; blades and flowers belong on thick
        // ground, otherwise they read as rivets at small sizes.
        if (rect.height < 30 || rect.width < 110) break;
        // Sparse tapered blades: low contrast, uneven spacing and height, so
        // the cap looks grown instead of patterned.
        final blade = Paint()..color = _lighten(fill, 0.2);
        for (double x = rect.left + 9; x < rect.right - 8; x += 15) {
          final drift = math.sin(x * 0.31) + math.sin(x * 0.07) * 0.7;
          final lift = 3.0 + (drift + 2) * 1.1;
          final lean = math.sin(x * 0.13) * 1.6;
          canvas.drawPath(
            Path()
              ..moveTo(x - 1.5, capBottom)
              ..quadraticBezierTo(
                  x + lean * 0.4, capBottom - lift * 0.7, x + lean, capBottom - lift)
              ..quadraticBezierTo(
                  x + lean * 0.7, capBottom - lift * 0.6, x + 1.5, capBottom)
              ..close(),
            blade,
          );
          x += math.sin(x * 0.9).abs() * 6;
        }
        // Tiny flowers dotted along the grass cap, no hard outline so they do
        // not read as rivets.
        for (double x = rect.left + 30; x < rect.right - 14; x += 96) {
          final center = Offset(x, rect.top + 4.4);
          final petal = Paint()..color = const Color(0xFFFFFBF0);
          for (var i = 0; i < 4; i++) {
            final angle = i * math.pi / 2;
            canvas.drawCircle(
              center + Offset(math.cos(angle) * 1.5, math.sin(angle) * 1.5),
              1.5,
              petal,
            );
          }
          canvas.drawCircle(
            center,
            1.1,
            Paint()..color = palette.accent,
          );
        }
        // Sparsely scattered pebbles, jittered off the grid so the soil reads
        // as earth instead of polka dots.
        final pebble = Paint()
          ..color = _darken(fill, 0.22).withValues(alpha: 0.45);
        for (double y = rect.top + capHeight + 18; y < rect.bottom - 6; y += 37) {
          for (double x = rect.left + 14; x < rect.right - 10; x += 61) {
            final jx = math.sin(x * 0.7 + y) * 9;
            final jy = math.cos(y * 0.4 + x) * 6;
            canvas.drawCircle(
              Offset(x + jx, y + jy),
              1.3 + math.sin(x + y).abs(),
              pebble,
            );
          }
        }
      case PlatformStyle.wood:
        final grain = Paint()
          ..color = _darken(fill, 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        for (double y = rect.top + 9; y < rect.bottom - 4; y += 11) {
          canvas.drawLine(
            Offset(rect.left + 5, y),
            Offset(rect.right - 5, y),
            grain,
          );
        }
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, rect.width, 4),
          Paint()..color = _lighten(fill, 0.28),
        );
      case PlatformStyle.stone:
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, rect.width, 4),
          Paint()..color = _lighten(fill, 0.3),
        );
        final crack = Paint()
          ..color = _darken(fill, 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        for (double x = rect.left + 18; x < rect.right - 10; x += 44) {
          canvas.drawPath(
            Path()
              ..moveTo(x, rect.top + 7)
              ..lineTo(x + 5, rect.top + 14)
              ..lineTo(x + 2, rect.top + 20),
            crack,
          );
        }
      case PlatformStyle.moonstone:
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, rect.width, 4),
          Paint()..color = _lighten(fill, 0.35),
        );
        final speck = Paint()..color = Colors.white.withValues(alpha: 0.5);
        for (double x = rect.left + 10; x < rect.right - 6; x += 26) {
          canvas.drawCircle(Offset(x, rect.top + 11), 1.3, speck);
        }
      case PlatformStyle.crystal:
        final facet = Paint()
          ..color = Colors.white.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        final h = rect.height;
        for (double x = rect.left - 4; x < rect.right; x += 18) {
          canvas.drawLine(
            Offset(x, rect.bottom),
            Offset(x + h * 0.7, rect.top),
            facet,
          );
        }
        canvas.drawCircle(
          Offset(rect.left + rect.width * 0.72, rect.top + h * 0.45),
          math.min(rect.width, h) * 0.16,
          Paint()..color = Colors.white.withValues(alpha: 0.6),
        );
    }

    canvas.restore();
  }
}

class MovingPlatform extends SolidBody {
  MovingPlatform(MoverSpec spec, this.look)
      : _spec = spec,
        _origin = Vector2(spec.x, spec.y),
        super(
          position: Vector2(spec.x, spec.y),
          size: Vector2(spec.w, spec.h),
          style: PlatformStyle.stone,
        );

  final MoverSpec _spec;
  final GameLook look;
  final Vector2 _origin;
  final Vector2 _delta = Vector2.zero();
  double _phase = 0;

  @override
  Vector2 get delta => _delta;

  @override
  void update(double dt) {
    super.update(dt);
    final previous = position.clone();
    _phase += dt * _spec.speed / math.max(_spec.range, 1) * 6;
    final offset = math.sin(_phase) * _spec.range;
    position
      ..setFrom(_origin)
      ..add(Vector2(
        _spec.axis == MoveAxis.horizontal ? offset : 0,
        _spec.axis == MoveAxis.vertical ? offset : 0,
      ));
    _delta
      ..setFrom(position)
      ..sub(previous);
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    drawPanel(canvas, rect, look.palette.stone, look.palette.outline,
        radius: 6, stroke: look.palette.borderWidth);
    canvas.drawRect(
      Rect.fromLTWH(3, 3, size.x - 6, 4),
      Paint()..color = _lighten(look.palette.stone, 0.4),
    );
    // Glowing runes suggest the platform is enchanted.
    final glow = Paint()
      ..color = look.theme.accent.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), 4, glow);
    canvas.drawLine(
        Offset(6, size.y / 2), Offset(size.x / 2 - 6, size.y / 2), glow);
    canvas.drawLine(
        Offset(size.x / 2 + 6, size.y / 2), Offset(size.x - 6, size.y / 2), glow);
  }
}

class Crate extends SolidBody {
  Crate(SolidSpec spec, this.look)
      : super(
          position: Vector2(spec.x, spec.y),
          size: Vector2(spec.w, spec.h),
          style: PlatformStyle.wood,
          crate: true,
        );

  final GameLook look;

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    drawPanel(canvas, rect, look.palette.wood, look.palette.outline,
        radius: 6, stroke: look.palette.borderWidth);
    final plank = Paint()
      ..color = _darken(look.palette.wood, 0.35)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(6, 6), Offset(size.x - 6, size.y - 6), plank);
    canvas.drawLine(Offset(size.x - 6, 6), Offset(6, size.y - 6), plank);
    canvas.drawLine(
        Offset(4, 4), Offset(size.x - 4, 4),
        Paint()
          ..color = _lighten(look.palette.wood, 0.25)
          ..strokeWidth = 3);
  }
}

class Hazard extends PositionComponent {
  Hazard(HazardSpec spec, this.look)
      : _spec = spec,
        super(
          position: Vector2(spec.x, spec.y),
          size: Vector2(spec.w, spec.h),
        );

  final HazardSpec _spec;
  final GameLook look;
  double _time = 0;

  Rect get rect => rectOf(this);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final palette = look.palette;
    final color = switch (_spec.kind) {
      HazardKind.thorns => _darken(palette.wood, 0.15),
      HazardKind.spikes => palette.stone,
      HazardKind.moonShards => const Color(0xFF9FD8FF),
    };
    final glow = _spec.kind == HazardKind.moonShards
        ? (math.sin(_time * 3) * 0.15 + 0.35)
        : 0.0;

    final count = math.max(2, (size.x / 22).floor());
    final step = size.x / count;
    final path = Path()..moveTo(0, size.y);
    for (var i = 0; i < count; i++) {
      final x = i * step;
      path
        ..lineTo(x + step / 2, 0)
        ..lineTo(x + step, size.y);
    }
    path.close();

    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = palette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    if (glow > 0) {
      canvas.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: glow),
      );
    }
  }
}

class Checkpoint extends PositionComponent {
  Checkpoint(CheckpointSpec spec, this.look)
      : super(
          position: Vector2(spec.x, spec.y),
          size: Vector2(52, 96),
        );

  final GameLook look;
  bool reached = false;
  double _time = 0;

  Rect get rect => rectOf(this);

  void activate() {
    reached = true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final palette = look.palette;
    final polePaint = Paint()
      ..color = look.palette.wood
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(10, size.y), Offset(10, 10), polePaint);

    if (reached) {
      canvas.drawCircle(
        Offset(10, 12),
        16,
        Paint()
          ..color = look.theme.accent.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    final wave = reached ? math.sin(_time * 3) * 4 : 0.0;
    final flag = Path()
      ..moveTo(12, 10)
      ..lineTo(46, 16 + wave)
      ..lineTo(30, 30)
      ..lineTo(12, 36)
      ..close();
    canvas.drawPath(
      flag,
      Paint()..color = reached ? look.theme.accent : palette.stone,
    );
    canvas.drawPath(
      flag,
      Paint()
        ..color = palette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    drawPanel(
      canvas,
      Rect.fromLTWH(0, size.y - 8, 22, 8),
      palette.stone,
      palette.outline,
      radius: 3,
      stroke: 2,
    );
  }
}

class GoalGate extends PositionComponent {
  GoalGate(Vector2 position, this.look)
      : super(position: position, size: Vector2(110, 150));

  final GameLook look;
  bool unlocked = false;
  double _time = 0;

  Rect get rect => rectOf(this);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
  }

  @override
  void render(Canvas canvas) {
    final palette = look.palette;
    final w = size.x;
    final h = size.y;
    final glowAlpha = unlocked ? 0.35 + math.sin(_time * 2.5) * 0.12 : 0.12;

    // Doorway glow.
    final doorway = Rect.fromLTWH(16, 34, w - 32, h - 34);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        doorway,
        topLeft: const Radius.circular(40),
        topRight: const Radius.circular(40),
      ),
      Paint()..color = look.theme.accent.withValues(alpha: glowAlpha),
    );

    // Burrow arch.
    final archPaint = Paint()..color = look.palette.wood;
    final arch = Path()
      ..moveTo(0, h)
      ..lineTo(0, 52)
      ..quadraticBezierTo(w / 2, -28, w, 52)
      ..lineTo(w, h)
      ..lineTo(w - 18, h)
      ..lineTo(w - 18, 60)
      ..quadraticBezierTo(w / 2, 2, 18, 60)
      ..lineTo(18, h)
      ..close();
    canvas.drawPath(arch, archPaint);
    canvas.drawPath(
      arch,
      Paint()
        ..color = palette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = palette.borderWidth,
    );

    // Sign of the gate: a little carrot above the arch.
    final carrotCenter = Offset(w / 2, 22);
    canvas.drawCircle(carrotCenter, 12, Paint()..color = palette.carrot);
    canvas.drawCircle(
      carrotCenter,
      12,
      Paint()
        ..color = palette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    if (unlocked) {
      for (var i = 0; i < 4; i++) {
        final angle = _time * 1.4 + i * math.pi / 2;
        final pos = Offset(
          w / 2 + math.cos(angle) * (w * 0.42),
          70 + math.sin(angle * 1.3) * 26,
        );
        canvas.drawCircle(
          pos,
          3,
          Paint()..color = Colors.white.withValues(alpha: 0.8),
        );
      }
    }
  }
}
