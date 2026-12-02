import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../level.dart';
import 'props.dart';

/// A patrolling critter. Every [EnemyKind] shares the same simple patrol logic
/// (walk between two bounds) and adds its own rhythm: slimes hop, wasps zigzag,
/// ghosts drift. Art is drawn from primitives, so no sprites are required.
class Enemy extends PositionComponent {
  Enemy(EnemySpec spec, this.look)
      : kind = spec.kind,
        _minX = spec.minX,
        _maxX = spec.maxX,
        _baseY = spec.y,
        _facing = 1,
        super(
          position: Vector2(spec.x, spec.y),
          size: Vector2(enemySizeFor(spec.kind).width,
              enemySizeFor(spec.kind).height),
        );

  final EnemyKind kind;
  final GameLook look;
  final double _minX;
  final double _maxX;
  final double _baseY;
  int _facing;
  double _time = 0;
  bool alive = true;

  Rect get rect => rectOf(this);

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;

    switch (kind) {
      case EnemyKind.mushroom:
        _patrol(dt, 58);
      case EnemyKind.beetle:
        _patrol(dt, 42);
        position.y = _baseY - math.sin(_time * 12).abs() * 1.5;
      case EnemyKind.slime:
        _patrol(dt, 66);
        // Squash on landing, stretch at the top of the hop.
        final hop = math.max(0.0, math.sin(_time * 3.4));
        position.y = _baseY - hop * 24;
      case EnemyKind.hedgehog:
        _patrol(dt, 52);
      case EnemyKind.eagle:
        _patrol(dt, 85);
        position.y = _baseY + math.sin(_time * 2.1) * 26;
      case EnemyKind.bat:
        _patrol(dt, 45);
        position.y = _baseY + math.sin(_time * 2.6) * 46;
      case EnemyKind.wasp:
        _patrol(dt, 112);
        position.y = _baseY + math.sin(_time * 4.2) * 18;
      case EnemyKind.ghost:
        _patrol(dt, 40);
        position.y = _baseY + math.sin(_time * 1.7) * 34;
    }
  }

  void _patrol(double dt, double speed) {
    position.x += _facing * speed * dt;
    if (position.x <= _minX) {
      position.x = _minX;
      _facing = 1;
    } else if (position.x + size.x >= _maxX) {
      position.x = _maxX - size.x;
      _facing = -1;
    }
  }

  @override
  void render(Canvas canvas) {
    switch (kind) {
      case EnemyKind.mushroom:
        _renderMushroom(canvas);
      case EnemyKind.beetle:
        _renderBeetle(canvas);
      case EnemyKind.slime:
        _renderSlime(canvas);
      case EnemyKind.hedgehog:
        _renderHedgehog(canvas);
      case EnemyKind.eagle:
        _renderEagle(canvas);
      case EnemyKind.bat:
        _renderBat(canvas);
      case EnemyKind.wasp:
        _renderWasp(canvas);
      case EnemyKind.ghost:
        _renderGhost(canvas);
    }
  }

  Paint get _outline => Paint()
    ..color = look.palette.outline
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  void _renderMushroom(Canvas canvas) {
    final w = size.x;
    final h = size.y;

    // Stem.
    drawPanel(
      canvas,
      Rect.fromLTWH(w * 0.24, h * 0.45, w * 0.52, h * 0.5),
      const Color(0xFFFFF3DA),
      look.palette.outline,
      radius: 10,
      stroke: 2,
    );
    // Cap.
    final cap = Path()
      ..moveTo(2, h * 0.52)
      ..quadraticBezierTo(w * 0.5, -h * 0.18, w - 2, h * 0.52)
      ..close();
    canvas.drawPath(cap, Paint()..color = const Color(0xFFD9534F));
    canvas.drawPath(cap, _outline);
    // Spots.
    final spot = Paint()..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawCircle(Offset(w * 0.36, h * 0.26), 3.5, spot);
    canvas.drawCircle(Offset(w * 0.62, h * 0.2), 2.8, spot);
    // Face.
    final eye = Paint()..color = look.palette.outline;
    final eyeY = h * 0.68;
    canvas.drawCircle(Offset(w * 0.4, eyeY), 2.6, eye);
    canvas.drawCircle(Offset(w * 0.6, eyeY), 2.6, eye);
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.78), width: 12, height: 8),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = look.palette.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Feet.
    final foot = Paint()..color = look.palette.outline.withValues(alpha: 0.5);
    canvas.drawOval(Rect.fromLTWH(w * 0.22, h - 7, 14, 7), foot);
    canvas.drawOval(Rect.fromLTWH(w * 0.56, h - 7, 14, 7), foot);
  }

  void _renderBeetle(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final leg = Paint()
      ..color = look.palette.outline
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    // Six legs, alternating a little with the walk cycle.
    final scuttle = math.sin(_time * 10) * 1.6;
    for (var i = 0; i < 3; i++) {
      final lx = w * (0.3 + i * 0.18);
      canvas.drawLine(
          Offset(lx, h * 0.7), Offset(lx - 4 + i * 2, h + scuttle), leg);
      canvas.drawLine(
          Offset(lx + 4, h * 0.7), Offset(lx + 2 + i * 2, h - scuttle), leg);
    }

    // Shell.
    final shell = Rect.fromLTWH(4, h * 0.18, w - 8, h * 0.62);
    canvas.drawOval(
      shell,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4E6E8E), Color(0xFF243B55)],
        ).createShader(shell),
    );
    canvas.drawOval(shell, _outline);
    // Carapace split + shine.
    canvas.drawLine(
      Offset(w * 0.5, h * 0.2),
      Offset(w * 0.5, h * 0.76),
      Paint()
        ..color = const Color(0xFF15263A)
        ..strokeWidth = 2,
    );
    canvas.drawArc(
      Rect.fromLTWH(w * 0.22, h * 0.26, w * 0.28, h * 0.24),
      -1.2,
      1.1,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // Head + antennae.
    canvas.drawCircle(
        Offset(w * 0.82, h * 0.34), h * 0.18, Paint()..color = const Color(0xFF15263A));
    canvas.drawLine(
        Offset(w * 0.86, h * 0.26), Offset(w * 0.98, h * 0.04), leg);
    canvas.drawLine(
        Offset(w * 0.78, h * 0.24), Offset(w * 0.72, h * 0.02), leg);
    canvas.drawCircle(
      Offset(w * 0.86, h * 0.32),
      2.4,
      Paint()..color = const Color(0xFFFFD166),
    );
  }

  void _renderSlime(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final hop = math.max(0.0, math.sin(_time * 3.4));
    final squash = 1 - hop * 0.12;
    final lift = h * 0.08 * hop;
    final body = Rect.fromLTWH(2, h * 0.2 + lift, w - 4, h * 0.74 * squash);

    final blob = Path()
      ..moveTo(body.left, body.bottom)
      ..cubicTo(body.left - 2, body.top + body.height * 0.5, body.left + 8,
          body.top, body.center.dx, body.top)
      ..cubicTo(body.right - 8, body.top, body.right + 2,
          body.top + body.height * 0.5, body.right, body.bottom)
      ..close();

    canvas.drawPath(
      blob,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8CE3C2), Color(0xFF3FA98A)],
        ).createShader(body),
    );
    canvas.drawPath(blob, _outline);
    // Glossy highlight.
    canvas.drawOval(
      Rect.fromLTWH(body.left + 6, body.top + 4, body.width * 0.34,
          body.height * 0.26),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    // Face.
    final eye = Paint()..color = const Color(0xFF1D4A3C);
    canvas.drawCircle(Offset(w * 0.36, body.top + body.height * 0.42), 3, eye);
    canvas.drawCircle(Offset(w * 0.64, body.top + body.height * 0.42), 3, eye);
    canvas.drawCircle(
        Offset(w * 0.34, body.top + body.height * 0.36), 1.2,
        Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(w * 0.62, body.top + body.height * 0.36), 1.2,
        Paint()..color = Colors.white);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, body.top + body.height * 0.62),
        width: 12,
        height: 7,
      ),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = const Color(0xFF1D4A3C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
  }

  void _renderHedgehog(Canvas canvas) {
    final w = size.x;
    final h = size.y;

    // Spines fanning out over the back.
    final spine = Paint()..color = const Color(0xFF6B4A34);
    for (var i = 0; i < 7; i++) {
      final angle = math.pi * (0.92 + i * 0.14);
      final base = Offset(w * 0.42, h * 0.5);
      final tip = Offset(
        base.dx + math.cos(angle) * w * 0.4,
        base.dy + math.sin(angle) * h * 0.5,
      );
      final path = Path()
        ..moveTo(base.dx + math.cos(angle - 0.35) * w * 0.18,
            base.dy + math.sin(angle - 0.35) * h * 0.24)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(base.dx + math.cos(angle + 0.35) * w * 0.18,
            base.dy + math.sin(angle + 0.35) * h * 0.24)
        ..close();
      canvas.drawPath(path, spine);
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF3E2A1D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    // Body + snout.
    canvas.drawOval(
      Rect.fromLTWH(w * 0.16, h * 0.4, w * 0.62, h * 0.46),
      Paint()..color = const Color(0xFFD9A878),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * 0.16, h * 0.4, w * 0.62, h * 0.46),
      _outline,
    );
    canvas.drawCircle(
        Offset(w * 0.76, h * 0.56), h * 0.16, Paint()..color = const Color(0xFFE8C39B));
    canvas.drawCircle(Offset(w * 0.76, h * 0.56), h * 0.16, _outline);
    canvas.drawCircle(
        Offset(w * 0.84, h * 0.56), 2.2, Paint()..color = const Color(0xFF3E2A1D));

    // Eye + feet.
    canvas.drawCircle(
        Offset(w * 0.78, h * 0.48), 2.4, Paint()..color = const Color(0xFF3E2A1D));
    final foot = Paint()..color = const Color(0xFF8C5A3C);
    canvas.drawOval(Rect.fromLTWH(w * 0.24, h - 6, 12, 6), foot);
    canvas.drawOval(Rect.fromLTWH(w * 0.46, h - 6, 12, 6), foot);
  }

  void _renderEagle(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final flap = math.sin(_time * 7) * 6;

    final feather = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF9B8069), Color(0xFF6C5A4E)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // One wing per side, with three feather tips that lift with the flap.
    Path wingFor(double dir) {
      final root = Offset(w * 0.5, h * 0.48);
      return Path()
        ..moveTo(root.dx, root.dy - h * 0.1)
        ..quadraticBezierTo(w * 0.5 + dir * w * 0.26, h * 0.08 - flap,
            w * 0.5 + dir * w * 0.48, h * 0.32 - flap)
        ..lineTo(w * 0.5 + dir * w * 0.34, h * 0.54 - flap * 0.4)
        ..lineTo(w * 0.5 + dir * w * 0.45, h * 0.36 - flap * 0.7)
        ..lineTo(w * 0.5 + dir * w * 0.3, h * 0.66)
        ..lineTo(w * 0.5 + dir * w * 0.16, h * 0.68)
        ..close();
    }

    final left = wingFor(-1);
    final right = wingFor(1);
    for (final wing in [left, right]) {
      canvas.drawPath(wing, feather);
      canvas.drawPath(wing, _outline);
    }

    // Tail fan.
    final tail = Path()
      ..moveTo(w * 0.44, h * 0.7)
      ..lineTo(w * 0.37, h * 0.98)
      ..lineTo(w * 0.5, h * 0.85)
      ..lineTo(w * 0.63, h * 0.98)
      ..lineTo(w * 0.56, h * 0.7)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFF54463C));
    canvas.drawPath(tail, _outline);

    // Body and the white head of a bald eagle.
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.58),
      width: w * 0.3,
      height: h * 0.5,
    );
    canvas.drawOval(bodyRect, Paint()..color = const Color(0xFF6C5A4E));
    canvas.drawOval(bodyRect, _outline);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.28),
      h * 0.2,
      Paint()..color = const Color(0xFFF8F3E9),
    );
    canvas.drawCircle(Offset(w * 0.5, h * 0.28), h * 0.2, _outline);

    // Eye + hooked beak facing the walking direction.
    final eye = Offset(w * (0.5 + _facing * 0.05), h * 0.25);
    canvas.drawCircle(eye, 2.6, Paint()..color = look.palette.outline);
    canvas.drawCircle(eye.translate(0.7, -0.7), 0.9, Paint()..color = Colors.white);
    final beak = Path()
      ..moveTo(w * (0.5 + _facing * 0.1), h * 0.29)
      ..quadraticBezierTo(w * (0.5 + _facing * 0.22), h * 0.31,
          w * (0.5 + _facing * 0.15), h * 0.4)
      ..lineTo(w * (0.5 + _facing * 0.07), h * 0.36)
      ..close();
    canvas.drawPath(beak, Paint()..color = const Color(0xFFE7A93C));
    canvas.drawPath(beak, _outline);
  }

  void _renderBat(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final flap = math.sin(_time * 9) * 7;
    final skin = Paint()..color = const Color(0xFF4E3861);
    final body = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5B4470), Color(0xFF2C2038)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // Scalloped wings: three finger points trailing towards the body.
    Path wingFor(double dir) {
      final root = Offset(w * 0.5, h * 0.46);
      return Path()
        ..moveTo(root.dx, root.dy - h * 0.08)
        ..quadraticBezierTo(w * 0.5 + dir * w * 0.24, h * 0.06 - flap,
            w * 0.5 + dir * w * 0.5, h * 0.3 - flap)
        ..quadraticBezierTo(w * 0.5 + dir * w * 0.36, h * 0.46,
            w * 0.5 + dir * w * 0.46, h * 0.58)
        ..quadraticBezierTo(w * 0.5 + dir * w * 0.32, h * 0.56,
            w * 0.5 + dir * w * 0.32, h * 0.72)
        ..quadraticBezierTo(w * 0.5 + dir * w * 0.2, h * 0.58, root.dx, h * 0.68)
        ..close();
    }

    final left = wingFor(-1);
    final right = wingFor(1);
    for (final wing in [left, right]) {
      canvas.drawPath(wing, skin);
      canvas.drawPath(wing, _outline);
    }

    // Ears.
    Path earFor(double dir) => Path()
      ..moveTo(w * 0.5 + dir * w * 0.05, h * 0.42)
      ..lineTo(w * 0.5 + dir * w * 0.13, h * 0.06)
      ..lineTo(w * 0.5 + dir * w * 0.17, h * 0.44)
      ..close();
    for (final dir in [-1.0, 1.0]) {
      final ear = earFor(dir);
      canvas.drawPath(ear, skin);
      canvas.drawPath(ear, _outline);
    }

    // Body.
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.62),
      width: w * 0.27,
      height: h * 0.55,
    );
    canvas.drawOval(bodyRect, body);
    canvas.drawOval(bodyRect, _outline);

    // Glowing eyes + tiny fangs.
    final glow = Paint()..color = look.palette.star.withValues(alpha: 0.35);
    for (final dx in [-0.05, 0.05]) {
      canvas.drawCircle(Offset(w * (0.5 + dx), h * 0.52), 4.5, glow);
      canvas.drawCircle(
          Offset(w * (0.5 + dx), h * 0.52), 2.2, Paint()..color = look.palette.star);
    }
    final fang = Paint()..color = Colors.white;
    for (final dx in [-0.035, 0.035]) {
      canvas.drawPath(
        Path()
          ..moveTo(w * (0.5 + dx) - 1.4, h * 0.62)
          ..lineTo(w * (0.5 + dx) + 1.4, h * 0.62)
          ..lineTo(w * (0.5 + dx), h * 0.68)
          ..close(),
        fang,
      );
    }
  }

  void _renderWasp(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final flap = math.sin(_time * 22) * 5;

    // Wings behind the body.
    final wing = Paint()..color = Colors.white.withValues(alpha: 0.55);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.52, h * 0.28 + flap),
        width: w * 0.34,
        height: h * 0.5,
      ),
      wing,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.4, h * 0.3 - flap),
        width: w * 0.3,
        height: h * 0.44,
      ),
      wing,
    );

    // Striped abdomen.
    final abdomen = Rect.fromLTWH(w * 0.16, h * 0.34, w * 0.52, h * 0.42);
    canvas.drawOval(abdomen, Paint()..color = const Color(0xFFF2C14E));
    canvas.drawOval(abdomen, _outline);
    final stripe = Paint()
      ..color = const Color(0xFF2F2A22)
      ..strokeWidth = 3.4;
    for (var i = 0; i < 3; i++) {
      final x = abdomen.left + abdomen.width * (0.24 + i * 0.22);
      canvas.drawLine(
        Offset(x, abdomen.top + 3),
        Offset(x - 2, abdomen.bottom - 3),
        stripe,
      );
    }
    // Stinger.
    final stinger = Path()
      ..moveTo(w * 0.16, h * 0.52)
      ..lineTo(w * 0.02, h * 0.62)
      ..lineTo(w * 0.17, h * 0.66)
      ..close();
    canvas.drawPath(stinger, Paint()..color = const Color(0xFF2F2A22));

    // Head, antennae and angry eye.
    canvas.drawCircle(
        Offset(w * 0.76, h * 0.46), h * 0.22, Paint()..color = const Color(0xFF2F2A22));
    final antenna = Paint()
      ..color = const Color(0xFF2F2A22)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(w * 0.8, h * 0.3), Offset(w * 0.92, h * 0.08), antenna);
    canvas.drawLine(
        Offset(w * 0.74, h * 0.3), Offset(w * 0.7, h * 0.06), antenna);
    canvas.drawCircle(
        Offset(w * 0.8, h * 0.44), 2.8, Paint()..color = const Color(0xFFFFF3D0));
    canvas.drawLine(
      Offset(w * 0.75, h * 0.38),
      Offset(w * 0.85, h * 0.41),
      Paint()
        ..color = const Color(0xFF2F2A22)
        ..strokeWidth = 1.8,
    );
  }

  void _renderGhost(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final bob = math.sin(_time * 2.2) * 2;
    final body = Rect.fromLTWH(2, 4 + bob, w - 4, h - 12);

    // Wavy bottom edge so it reads as a floating sheet.
    final path = Path()
      ..moveTo(body.left, body.top + body.height * 0.6)
      ..quadraticBezierTo(body.left, body.top, body.center.dx, body.top)
      ..quadraticBezierTo(body.right, body.top, body.right, body.top + body.height * 0.6);
    for (var i = 0; i < 4; i++) {
      final x1 = body.right - body.width * (i / 4);
      final x2 = body.right - body.width * ((i + 0.5) / 4);
      path.quadraticBezierTo(
        x1,
        body.bottom + (i.isEven ? 4 : -2),
        x2,
        body.bottom - 2,
      );
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE6E1F5), Color(0xFFA99BD1)],
        ).createShader(body),
    );
    canvas.drawPath(path, _outline);

    // Hollow eyes and a small mouth.
    final eye = Paint()..color = const Color(0xFF3B2E4A);
    canvas.drawOval(
        Rect.fromLTWH(w * 0.3, h * 0.36, w * 0.14, h * 0.18), eye);
    canvas.drawOval(
        Rect.fromLTWH(w * 0.56, h * 0.36, w * 0.14, h * 0.18), eye);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.43, h * 0.62, w * 0.14, h * 0.1),
      eye,
    );
    // Cheek blush keeps it friendly for a family audience.
    final blush = Paint()..color = const Color(0xFFF3B6C0).withValues(alpha: 0.7);
    canvas.drawCircle(Offset(w * 0.26, h * 0.6), 3.4, blush);
    canvas.drawCircle(Offset(w * 0.74, h * 0.6), 3.4, blush);
  }
}
