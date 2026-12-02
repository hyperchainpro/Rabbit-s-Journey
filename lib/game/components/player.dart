import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../level.dart';
import '../rabbit_game.dart';
import 'props.dart';

const double kPlayerWidth = 44;
const double kPlayerHeight = 56;

const double kGravity = 2000;
const double kMoveSpeed = 330;
const double kJumpVelocity = 880;
const double kMaxFallSpeed = 1150;
const double kCoyoteTime = 0.12;
const double kJumpBufferTime = 0.14;
const double kDashSpeed = 760;
const double kDashDuration = 0.16;
const double kDashCooldown = 0.55;

/// The snow-white rabbit. Physics is resolved manually against [game.solids]
/// so movement stays identical across devices and frame rates.
class _DustPuff {
  _DustPuff({
    required this.world,
    required this.velocity,
    required this.life,
    required this.radius,
  });

  final Vector2 world;
  final Vector2 velocity;
  double life;
  final double radius;
}

class Player extends PositionComponent {
  Player({
    required Vector2 position,
    required this.game,
    required this.look,
    required this.allowDoubleJump,
    required this.allowDash,
  }) : super(position: position, size: Vector2(kPlayerWidth, kPlayerHeight));

  final RabbitGame game;
  final GameLook look;
  final bool allowDoubleJump;
  final bool allowDash;

  final Vector2 velocity = Vector2.zero();

  bool onGround = false;
  int facing = 1;
  int jumpsUsed = 0;

  double _axis = 0;
  double _coyote = 0;
  double _jumpBuffer = 0;
  double _dashTimer = 0;
  double _dashCooldownTimer = 0;
  double _dashDirection = 1;
  double _invincible = 0;
  double _shieldTimer = 0;
  double _speedTimer = 0;
  double _magnetTimer = 0;
  double _anim = 0;
  double _squash = 0;
  double _stretch = 0;
  bool _jumpHeld = false;
  SolidBody? _support;
  final List<_DustPuff> _dust = <_DustPuff>[];

  bool get isDashing => _dashTimer > 0;
  bool get isInvincible => _invincible > 0 || isDashing;
  bool get shieldActive => _shieldTimer > 0;
  bool get speedActive => _speedTimer > 0;
  bool get magnetActive => _magnetTimer > 0;
  bool get canDashAgain => allowDash && _dashCooldownTimer <= 0;
  double get dashCooldownRatio =>
      allowDash ? (1 - _dashCooldownTimer / kDashCooldown).clamp(0.0, 1.0) : 0;

  Rect get rect => Rect.fromLTWH(position.x, position.y, size.x, size.y);

  Offset get centerPoint => Offset(
        position.x + size.x / 2,
        position.y + size.y / 2,
      );

  void setAxis(double axis) {
    _axis = axis.clamp(-1.0, 1.0);
  }

  void requestJump() {
    // Jumping starts on the press, never on the release — exactly like Mario.
    // The impulse is applied in the same tick as the touch so the hop and the
    // tap feel like one event; the buffer still catches slightly early taps.
    _jumpBuffer = kJumpBufferTime;
    _jumpHeld = true;
    _tryJump();
  }

  /// Mario-style variable jump height: letting go while still rising cuts the
  /// arc short, holding keeps the full jump. Without this every jump would be
  /// the same fixed parabola and the controls would feel stiff.
  void releaseJump() {
    _jumpHeld = false;
    if (velocity.y < -200) {
      velocity.y *= 0.5;
    }
  }

  void requestDash() {
    if (!allowDash) return;
    if (_dashTimer > 0 || _dashCooldownTimer > 0) return;
    _dashTimer = kDashDuration;
    _dashCooldownTimer = kDashCooldown;
    _dashDirection = facing.toDouble();
    velocity.y = 0;
    _stretch = 0.7;
    _squash = 0;
    game.feedback.dash();
  }

  void applyPowerUp(PowerUpKind kind) {
    switch (kind) {
      case PowerUpKind.speed:
        _speedTimer = 9;
      case PowerUpKind.shield:
        _shieldTimer = 14;
      case PowerUpKind.magnet:
        _magnetTimer = 10;
    }
    game.feedback.powerUp();
  }

  void consumeShield() {
    _shieldTimer = 0;
  }

  void startInvincible(double seconds) {
    _invincible = math.max(_invincible, seconds);
  }

  void knockBack() {
    velocity.y = -380;
    velocity.x = -facing * 40;
    position.x -= facing * 18;
  }

  void respawnAt(Vector2 point) {
    position.setFrom(point);
    velocity.setZero();
    _dashTimer = 0;
    _dashCooldownTimer = 0;
    _jumpBuffer = 0;
    _jumpHeld = false;
    _coyote = 0;
    onGround = false;
    _support = null;
    _dust.clear();
    startInvincible(1.8);
  }

  void resetTimers() {
    _invincible = 0;
    _shieldTimer = 0;
    _speedTimer = 0;
    _magnetTimer = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _anim += dt;
    _tickTimers(dt);

    // Ride moving platforms.
    final support = _support;
    if (support != null && onGround && support.delta.length2 > 0.0001) {
      position.add(support.delta);
    }

    // ---- horizontal
    if (isDashing) {
      position.x += _dashDirection * kDashSpeed * dt;
    } else {
      final speed = _speedTimer > 0 ? kMoveSpeed * 1.55 : kMoveSpeed;
      position.x += _axis * speed * dt;
      if (_axis.abs() > 0.05) {
        facing = _axis > 0 ? 1 : -1;
      }
    }
    _resolveHorizontal();

    // ---- vertical
    final previousBottom = position.y + size.y;
    final previousTop = position.y;
    if (isDashing) {
      velocity.y = 0;
    } else {
      // Lighter gravity while rising with the button held, a short apex hang
      // and a heavier fall: the jump gains height on request but the rabbit
      // still comes back down briskly.
      final rising = velocity.y < 0;
      final hang = rising && velocity.y > -150;
      final scale = rising
          ? (_jumpHeld ? (hang ? 0.86 : 1.0) : 1.15)
          : 1.30;
      velocity.y = math.min(velocity.y + kGravity * scale * dt, kMaxFallSpeed);
    }
    position.y += velocity.y * dt;
    _resolveVertical(previousBottom, previousTop);

    // ---- ground bookkeeping
    if (onGround) {
      _coyote = kCoyoteTime;
      jumpsUsed = 0;
    } else {
      _coyote = math.max(0, _coyote - dt);
    }

    // ---- jumping
    if (_jumpBuffer > 0) {
      _jumpBuffer -= dt;
      _tryJump();
    }

    if (_squash > 0) {
      _squash = math.max(0, _squash - dt * 5);
    }
    if (_stretch > 0) {
      _stretch = math.max(0, _stretch - dt * 6);
    }
    _tickDust(dt);

    position.x =
        position.x.clamp(0.0, math.max(0.0, game.level.width - size.x));
    if (position.y < -200) {
      position.y = -200;
      velocity.y = 0;
    }
  }

  void _tickTimers(double dt) {
    _invincible = math.max(0, _invincible - dt);
    _shieldTimer = math.max(0, _shieldTimer - dt);
    _speedTimer = math.max(0, _speedTimer - dt);
    _magnetTimer = math.max(0, _magnetTimer - dt);
    _dashTimer = math.max(0, _dashTimer - dt);
    _dashCooldownTimer = math.max(0, _dashCooldownTimer - dt);
  }

  void _tryJump() {
    if (onGround || _coyote > 0) {
      velocity.y = -kJumpVelocity;
      onGround = false;
      _coyote = 0;
      _jumpBuffer = 0;
      jumpsUsed = 1;
      _stretch = 1;
      _squash = 0;
      _spawnDust(1);
      game.feedback.jump();
    } else if (allowDoubleJump && jumpsUsed < 2) {
      velocity.y = -kJumpVelocity * 0.92;
      jumpsUsed = 2;
      _jumpBuffer = 0;
      _stretch = 1;
      _spawnDust(0.7);
      game.feedback.doubleJump();
    }
  }

  /// Small cream puffs under the feet: the classic platformer tell that a
  /// take-off or a landing carried weight.
  void _spawnDust(double strength) {
    for (var i = 0; i < 6; i++) {
      final side = i.isEven ? 1.0 : -1.0;
      final spread = 24.0 + (i % 3) * 16;
      _dust.add(
        _DustPuff(
          world: Vector2(
            position.x + size.x * (0.5 + side * 0.22),
            position.y + size.y - 2,
          ),
          velocity: Vector2(
            side * spread * (0.45 + 0.55 * strength),
            -14 - (i % 3) * 10,
          ),
          life: 0.30 + (i % 2) * 0.08,
          radius: 2.6 + (i % 3) * 1.4,
        ),
      );
    }
  }

  void _tickDust(double dt) {
    for (final puff in _dust) {
      puff.life -= dt;
      puff.world.x += puff.velocity.x * dt;
      puff.world.y += puff.velocity.y * dt;
      puff.velocity.y += 180 * dt;
    }
    _dust.removeWhere((puff) => puff.life <= 0);
  }

  void _resolveHorizontal() {
    for (final solid in game.solids) {
      if (solid.oneWay) continue;
      final solidRect = solid.rect;
      final bounds = rect;
      if (!bounds.overlaps(solidRect)) continue;
      if (bounds.center.dx < solidRect.center.dx) {
        position.x = solidRect.left - size.x;
      } else {
        position.x = solidRect.right;
      }
    }
  }

  void _resolveVertical(double previousBottom, double previousTop) {
    // Remember the fall speed before the collision zeroes it out.
    final impact = velocity.y;
    onGround = false;
    _support = null;

    double? landingY;
    SolidBody? landingOn;

    for (final solid in game.solids) {
      final solidRect = solid.rect;
      final bounds = rect;
      if (!bounds.overlaps(solidRect)) continue;

      if (solid.oneWay) {
        if (velocity.y < 0) continue;
        if (previousBottom > solidRect.top + 8) continue;
      }

      if (velocity.y >= 0) {
        if (landingY == null || solidRect.top < landingY) {
          landingY = solidRect.top;
          landingOn = solid;
        }
      } else if (previousTop >= solidRect.bottom - 10) {
        position.y = solidRect.bottom;
        velocity.y = 0;
      }
    }

    if (landingY != null && landingOn != null) {
      position.y = landingY - size.y;
      velocity.y = 0;
      onGround = true;
      _support = landingOn;
      jumpsUsed = 0;
      if (impact > 260) {
        _squash = math.min(1.0, math.max(0.3, impact / kMaxFallSpeed));
        _stretch = 0;
        _spawnDust(impact / kMaxFallSpeed);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final palette = look.palette;
    final w = size.x;
    final h = size.y;
    // Squash and stretch around the feet, so the rabbit never floats off the
    // ground when it lands or jumps.
    final scaleX = 1 - _squash * 0.14 + _stretch * 0.05;
    final scaleY = 1 + _squash * 0.16 - _stretch * 0.08;
    // Small idle life: a blink every few seconds and ears that sway with the
    // movement, faster while airborne.
    final blink = !isDashing && (_anim % 3.4) > 3.2;
    final sway =
        math.sin(_anim * (onGround ? 4.2 : 9)) * (onGround ? 0.05 : 0.15);

    // Ground shadow.
    canvas.drawOval(
      Rect.fromLTWH(w * 0.14, h - 7, w * 0.72, 7),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    for (final puff in _dust) {
      final alpha = (puff.life / 0.38).clamp(0.0, 1.0).toDouble();
      canvas.drawCircle(
        Offset(puff.world.x - position.x, puff.world.y - position.y),
        puff.radius * (0.6 + alpha * 0.7),
        Paint()..color = Colors.white.withValues(alpha: alpha * 0.7),
      );
    }

    if (isInvincible && !isDashing && (_anim * 14).floor().isEven) {
      // Blink while the invincibility frames run out.
      canvas.saveLayer(
        Rect.fromLTWH(-20, -20, w + 40, h + 40),
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
    }

    canvas.save();
    canvas.translate(w / 2, h);
    canvas.scale(scaleX, scaleY);
    canvas.translate(-w / 2, -h);
    if (facing < 0) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }

    final outline = Paint()
      ..color = palette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final fur = Paint()..color = const Color(0xFFFFFDF8);

    // Ears (behind the head).
    _ear(canvas, Offset(w * 0.36, h * 0.2), -0.18 + sway, fur, outline);
    _ear(canvas, Offset(w * 0.64, h * 0.18), 0.14 + sway, fur, outline);

    // Tail.
    canvas.drawCircle(Offset(w * 0.09, h * 0.7), 6, fur);
    canvas.drawCircle(Offset(w * 0.09, h * 0.7), 6, outline);

    // Body.
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.44, w * 0.68, h * 0.5),
      const Radius.circular(15),
    );
    canvas.drawRRect(body, fur);
    canvas.drawRRect(body, outline);

    // Belly.
    canvas.drawOval(
      Rect.fromLTWH(w * 0.34, h * 0.58, w * 0.34, h * 0.3),
      Paint()..color = const Color(0xFFD9D4C8),
    );

    // Head.
    canvas.drawCircle(Offset(w * 0.52, h * 0.34), 16, fur);
    canvas.drawCircle(Offset(w * 0.52, h * 0.34), 16, outline);

    // Eyes (closed for a couple of frames while blinking).
    if (blink) {
      final lash = Paint()
        ..color = palette.outline
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
          Offset(w * 0.40, h * 0.335), Offset(w * 0.48, h * 0.335), lash);
      canvas.drawLine(
          Offset(w * 0.58, h * 0.335), Offset(w * 0.66, h * 0.335), lash);
    } else {
      canvas.drawCircle(
          Offset(w * 0.44, h * 0.33), 5, Paint()..color = Colors.white);
      canvas.drawCircle(
          Offset(w * 0.62, h * 0.33), 5, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(w * 0.45, h * 0.34), 3.4,
          Paint()..color = const Color(0xFF2F6BD8));
      canvas.drawCircle(Offset(w * 0.63, h * 0.34), 3.4,
          Paint()..color = const Color(0xFF2F6BD8));
      canvas.drawCircle(
          Offset(w * 0.46, h * 0.325), 1.2, Paint()..color = Colors.white);
      canvas.drawCircle(
          Offset(w * 0.64, h * 0.325), 1.2, Paint()..color = Colors.white);
    }

    // Cheeks.
    canvas.drawCircle(Offset(w * 0.335, h * 0.41), 3.4,
        Paint()..color = const Color(0xFFF6BFC6).withValues(alpha: 0.8));
    canvas.drawCircle(Offset(w * 0.715, h * 0.41), 3.4,
        Paint()..color = const Color(0xFFF6BFC6).withValues(alpha: 0.8));

    // Nose + muzzle.
    canvas.drawCircle(Offset(w * 0.53, h * 0.42), 2.4,
        Paint()..color = const Color(0xFFE48A8A));

    // Scarf.
    final scarf = Paint()..color = const Color(0xFFE7A93C);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.44, w * 0.5, 8),
        const Radius.circular(4),
      ),
      scarf,
    );
    // The scarf flutters behind the rabbit, more while running or falling.
    final flutter = math.sin(_anim * 9) * (onGround ? 2.0 : 3.4);
    final scarfTail = Path()
      ..moveTo(w * 0.3, h * 0.48)
      ..lineTo(w * 0.16 + flutter, h * 0.66)
      ..lineTo(w * 0.31, h * 0.62 + flutter * 0.4)
      ..close();
    canvas.drawPath(scarfTail, scarf);

    // Feet.
    canvas.drawOval(
      Rect.fromLTWH(w * 0.2, h - 9, w * 0.24, 8),
      Paint()..color = const Color(0xFFF3EFE6),
    );
    canvas.drawOval(
      Rect.fromLTWH(w * 0.56, h - 9, w * 0.24, 8),
      Paint()..color = const Color(0xFFF3EFE6),
    );

    canvas.restore();

    if (isInvincible && !isDashing && (_anim * 14).floor().isEven) {
      canvas.restore();
    }

    if (shieldActive) {
      canvas.drawCircle(
        Offset(w / 2, h / 2),
        w * 0.85,
        Paint()
          ..color = palette.crystal.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      canvas.drawCircle(
        Offset(w / 2, h / 2),
        w * 0.85,
        Paint()..color = palette.crystal.withValues(alpha: 0.12),
      );
    }

    if (speedActive) {
      final line = Paint()
        ..color = palette.accent.withValues(alpha: 0.7)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final y = h * 0.45 + i * 8;
        canvas.drawLine(Offset(-12 - i * 3, y), Offset(-2, y), line);
      }
    }

    if (magnetActive) {
      final ring = Paint()
        ..color = palette.danger.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final pulse = 26 + math.sin(_anim * 5) * 4;
      canvas.drawCircle(Offset(w / 2, h / 2), pulse, ring);
    }
  }

  void _ear(
    Canvas canvas,
    Offset base,
    double tilt,
    Paint fur,
    Paint outline,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(tilt);
    final ear = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 13, height: 30),
      const Radius.circular(7),
    );
    canvas.drawRRect(ear, fur);
    canvas.drawRRect(ear, outline);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 2), width: 6, height: 18),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFF3B6C0),
    );
    canvas.restore();
  }
}
