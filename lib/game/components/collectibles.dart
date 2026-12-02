import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../level.dart';
import 'props.dart';

Path _starPath(Rect rect, {int points = 5}) {
  final path = Path();
  final center = rect.center;
  final outer = rect.width / 2;
  final inner = outer * 0.45;
  for (var i = 0; i < points * 2; i++) {
    final radius = i.isEven ? outer : inner;
    final angle = -math.pi / 2 + i * math.pi / points;
    final point = Offset(
      center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius,
    );
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  return path..close();
}

class Collectible extends PositionComponent {
  Collectible(CollectibleSpec spec, this.look)
      : kind = spec.kind,
        _baseY = spec.y + 13,
        super(
          position: Vector2(spec.x + 13, spec.y + 13),
          size: Vector2(26, 26),
          anchor: Anchor.center,
        );

  final CollectibleKind kind;
  final GameLook look;
  final double _baseY;
  double _time = math.Random().nextDouble() * 3;
  bool collected = false;
  bool attracted = false;

  Rect get hitRect => Rect.fromCenter(
        center: position.toOffset(),
        width: 32,
        height: 32,
      );

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    if (!attracted) {
      position.y = _baseY + math.sin(_time * 3) * 5;
    }
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final palette = look.palette;

    switch (kind) {
      case CollectibleKind.carrot:
        final light = Color.lerp(palette.carrot, Colors.white, 0.42)!;
        final dark = Color.lerp(palette.carrot, Colors.black, 0.28)!;
        // Warm halo makes the carrot readable against grass.
        canvas.drawCircle(
          center,
          14.5,
          Paint()..color = palette.carrot.withValues(alpha: 0.16),
        );
        final body = Path()
          ..moveTo(center.dx - 7.5, center.dy - 5)
          ..quadraticBezierTo(
              center.dx - 5.2, center.dy + 12, center.dx, center.dy + 15)
          ..quadraticBezierTo(
              center.dx + 5.2, center.dy + 12, center.dx + 7.5, center.dy - 5)
          ..close();
        canvas.drawPath(
          body,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [light, palette.carrot, dark],
            ).createShader(Rect.fromCircle(center: center, radius: 16)),
        );
        // Carved ridges.
        final ridge = Paint()
          ..color = dark.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round;
        for (var i = -1; i <= 1; i++) {
          canvas.drawLine(
            Offset(center.dx + i * 3.4, center.dy - 1),
            Offset(center.dx + i * 1.8, center.dy + 9),
            ridge,
          );
        }
        canvas.drawPath(
          body,
          Paint()
            ..color = palette.outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawOval(
          Rect.fromCenter(
              center: center.translate(-2.6, 1), width: 3, height: 8),
          Paint()..color = Colors.white.withValues(alpha: 0.55),
        );
        // Leaves, outlined so they stay crisp when scaled down.
        for (var i = 0; i < 3; i++) {
          final angle = (i - 1) * 0.55;
          canvas.save();
          canvas.translate(center.dx + (i - 1) * 4.0, center.dy - 8);
          canvas.rotate(angle);
          final leaf = RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: 6.4, height: 11),
            const Radius.circular(3.2),
          );
          canvas.drawRRect(
              leaf, Paint()..color = Color.lerp(palette.forest, Colors.white, 0.18)!);
          canvas.drawRRect(
            leaf,
            Paint()
              ..color = palette.outline
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
          canvas.restore();
        }
      case CollectibleKind.star:
        canvas.drawCircle(
          center,
          15,
          Paint()..color = palette.star.withValues(alpha: 0.2),
        );
        final path = _starPath(Rect.fromCenter(
            center: center, width: size.x, height: size.y));
        canvas.drawPath(
          path,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [
                Colors.white,
                Color.lerp(palette.star, Colors.white, 0.25)!,
                palette.star,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: 16)),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = palette.outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        final sparkle = Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        canvas.drawCircle(center.translate(-3, -3), 2.2, sparkle);
        canvas.drawLine(
          center.translate(5, -8),
          center.translate(5, -4),
          sparkle,
        );
      case CollectibleKind.crystal:
        canvas.drawCircle(
          center,
          16,
          Paint()..color = palette.crystal.withValues(alpha: 0.22),
        );
        final path = Path()
          ..moveTo(center.dx, center.dy - 12)
          ..lineTo(center.dx + 9, center.dy)
          ..lineTo(center.dx, center.dy + 12)
          ..lineTo(center.dx - 9, center.dy)
          ..close();
        canvas.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                palette.crystal,
                Color.lerp(palette.crystal, Colors.black, 0.3)!,
              ],
            ).createShader(Rect.fromCircle(center: center, radius: 14)),
        );
        // Inner facet lines.
        final facet = Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke;
        canvas.drawLine(
          Offset(center.dx, center.dy - 12),
          Offset(center.dx - 4, center.dy),
          facet,
        );
        canvas.drawLine(
          Offset(center.dx, center.dy + 12),
          Offset(center.dx + 4, center.dy),
          facet,
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = palette.outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy - 12)
            ..lineTo(center.dx - 4, center.dy)
            ..lineTo(center.dx, center.dy + 4)
            ..close(),
          Paint()..color = Colors.white.withValues(alpha: 0.6),
        );
    }
  }
}

class PowerUp extends PositionComponent {
  PowerUp(PowerUpSpec spec, this.kind, this.look)
      : _baseY = spec.y + 18,
        super(
          position: Vector2(spec.x + 18, spec.y + 18),
          size: Vector2(36, 36),
          anchor: Anchor.center,
        );

  final PowerUpKind kind;
  final GameLook look;
  final double _baseY;
  double _time = 0;
  bool taken = false;

  Rect get hitRect => Rect.fromCenter(
        center: position.toOffset(),
        width: 40,
        height: 40,
      );

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    position.y = _baseY + math.sin(_time * 2.4) * 6;
  }

  Color get _color => switch (kind) {
        PowerUpKind.speed => look.palette.accent,
        PowerUpKind.shield => look.palette.crystal,
        PowerUpKind.magnet => look.palette.danger,
      };

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x / 2, size.y / 2);
    final palette = look.palette;
    final bubble = Rect.fromCenter(center: center, width: 34, height: 34);

    canvas.drawCircle(
      center,
      18,
      Paint()..color = _color.withValues(alpha: 0.25),
    );
    drawPanel(canvas, bubble, palette.cream, palette.outline,
        radius: 17, stroke: 3);

    final icon = Paint()
      ..color = _color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    switch (kind) {
      case PowerUpKind.speed:
        final bolt = Path()
          ..moveTo(center.dx + 3, center.dy - 11)
          ..lineTo(center.dx - 6, center.dy + 1)
          ..lineTo(center.dx - 1, center.dy + 1)
          ..lineTo(center.dx - 3, center.dy + 11)
          ..lineTo(center.dx + 7, center.dy - 2)
          ..lineTo(center.dx + 1, center.dy - 2)
          ..close();
        canvas.drawPath(bolt, Paint()..color = _color);
      case PowerUpKind.shield:
        final shield = Path()
          ..moveTo(center.dx, center.dy - 11)
          ..lineTo(center.dx + 9, center.dy - 6)
          ..lineTo(center.dx + 7, center.dy + 6)
          ..quadraticBezierTo(
              center.dx, center.dy + 13, center.dx - 7, center.dy + 6)
          ..lineTo(center.dx - 9, center.dy - 6)
          ..close();
        canvas.drawPath(shield, Paint()..color = _color.withValues(alpha: 0.4));
        canvas.drawPath(shield, icon);
      case PowerUpKind.magnet:
        canvas.drawArc(
          Rect.fromCenter(center: center, width: 20, height: 20),
          math.pi,
          math.pi,
          false,
          icon,
        );
        canvas.drawLine(
          Offset(center.dx - 10, center.dy),
          Offset(center.dx - 10, center.dy + 8),
          icon,
        );
        canvas.drawLine(
          Offset(center.dx + 10, center.dy),
          Offset(center.dx + 10, center.dy + 8),
          icon,
        );
    }
  }
}
