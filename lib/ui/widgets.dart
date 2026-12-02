import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/palette.dart';

class CozyPanel extends StatelessWidget {
  const CozyPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color,
    this.radius = 26,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.cream,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: palette.outline,
          width: palette.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.outline.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class StarRow extends StatelessWidget {
  const StarRow({
    super.key,
    required this.earned,
    this.total = 3,
    this.size = 26,
  });

  final int earned;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Padding(
            padding: EdgeInsets.only(right: i == total - 1 ? 0 : size * 0.12),
            child: CustomPaint(
              size: Size.square(size),
              painter: _StarPainter(
                filled: i < earned,
                filledColor: palette.star,
                emptyColor: palette.cream,
                outline: palette.outline,
              ),
            ),
          ),
      ],
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter({
    required this.filled,
    required this.filledColor,
    required this.emptyColor,
    required this.outline,
  });

  final bool filled;
  final Color filledColor;
  final Color emptyColor;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width / 2 - 1;
    final inner = outer * 0.45;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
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
    path.close();
    canvas.drawPath(path, Paint()..color = filled ? filledColor : emptyColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_StarPainter oldDelegate) =>
      oldDelegate.filled != filled ||
      oldDelegate.filledColor != filledColor ||
      oldDelegate.outline != outline;
}

/// Decorative background used by the menu screens.
class MenuBackground extends StatelessWidget {
  const MenuBackground({super.key, this.starry = false});

  final bool starry;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return CustomPaint(
      painter: _MenuBackgroundPainter(palette: palette, starry: starry),
      size: Size.infinite,
    );
  }
}

class _MenuBackgroundPainter extends CustomPainter {
  const _MenuBackgroundPainter({required this.palette, required this.starry});

  final CozyPalette palette;
  final bool starry;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: starry
              ? [palette.night, palette.primaryDark]
              : [palette.sky, palette.cream],
        ).createShader(rect),
    );

    if (starry) {
      final dots = Paint()..color = Colors.white.withValues(alpha: 0.7);
      for (var i = 0; i < 60; i++) {
        final dx = ((i * 97) % 100) / 100 * size.width;
        final dy = ((i * 53) % 60) / 100 * size.height;
        canvas.drawCircle(Offset(dx, dy), i % 6 == 0 ? 2 : 1.2, dots);
      }
    }

    _hills(canvas, size, palette.forest.withValues(alpha: 0.35), 0.72, 26, 340);
    _hills(canvas, size, palette.forest.withValues(alpha: 0.55), 0.86, 34, 260);
    _hills(canvas, size, palette.primaryDark.withValues(alpha: 0.4), 1.0, 28, 200);
  }

  void _hills(
    Canvas canvas,
    Size size,
    Color color,
    double baseline,
    double amplitude,
    double wavelength,
  ) {
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width + 20; x += 12) {
      final y = size.height * baseline -
          math.sin(x / wavelength * 2 * math.pi) * amplitude -
          math.sin(x / (wavelength * 0.5) * 2 * math.pi) * amplitude * 0.4;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MenuBackgroundPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.starry != starry;
}

/// The snow-white rabbit mascot, drawn with primitives so the game ships
/// without any binary art assets.
class RabbitMascot extends StatelessWidget {
  const RabbitMascot({super.key, required this.size, this.bob = 0});

  final Size size;
  final double bob;

  @override
  Widget build(BuildContext context) {
    final palette = CozyPalette.of(AppStateScope.of(context).highContrast);
    return CustomPaint(
      size: size,
      painter: _RabbitPainter(palette: palette, bob: bob),
    );
  }
}

class _RabbitPainter extends CustomPainter {
  const _RabbitPainter({required this.palette, required this.bob});

  final CozyPalette palette;
  final double bob;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(0, bob);
    final w = size.width;
    final h = size.height;
    final outline = Paint()
      ..color = palette.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final fur = Paint()..color = const Color(0xFFFFFDF8);

    // Ears.
    _ear(canvas, Offset(w * 0.36, h * 0.22), -0.16, w, h, fur, outline);
    _ear(canvas, Offset(w * 0.63, h * 0.2), 0.12, w, h, fur, outline);

    // Tail.
    canvas.drawCircle(Offset(w * 0.17, h * 0.72), w * 0.06, fur);
    canvas.drawCircle(Offset(w * 0.17, h * 0.72), w * 0.06, outline);

    // Body.
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.46, w * 0.52, h * 0.44),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(body, fur);
    canvas.drawRRect(body, outline);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.38, h * 0.58, w * 0.24, h * 0.24),
      Paint()..color = const Color(0xFFDFD9CD),
    );

    // Head.
    canvas.drawCircle(Offset(w * 0.5, h * 0.38), w * 0.2, fur);
    canvas.drawCircle(Offset(w * 0.5, h * 0.38), w * 0.2, outline);

    // Eyes.
    final eyeWhite = Paint()..color = Colors.white;
    final eyeBlue = Paint()..color = const Color(0xFF2F6BD8);
    canvas.drawCircle(Offset(w * 0.43, h * 0.37), w * 0.062, eyeWhite);
    canvas.drawCircle(Offset(w * 0.58, h * 0.37), w * 0.062, eyeWhite);
    canvas.drawCircle(Offset(w * 0.435, h * 0.375), w * 0.045, eyeBlue);
    canvas.drawCircle(Offset(w * 0.585, h * 0.375), w * 0.045, eyeBlue);
    canvas.drawCircle(
        Offset(w * 0.44, h * 0.36), w * 0.016, Paint()..color = Colors.white);
    canvas.drawCircle(
        Offset(w * 0.59, h * 0.36), w * 0.016, Paint()..color = Colors.white);

    // Nose.
    canvas.drawCircle(
        Offset(w * 0.505, h * 0.44), w * 0.022,
        Paint()..color = const Color(0xFFE48A8A));

    // Scarf.
    final scarf = Paint()..color = palette.accent;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.32, h * 0.47, w * 0.36, h * 0.06),
        Radius.circular(w * 0.03),
      ),
      scarf,
    );
    final tail = Path()
      ..moveTo(w * 0.34, h * 0.52)
      ..lineTo(w * 0.24, h * 0.68)
      ..lineTo(w * 0.36, h * 0.63)
      ..close();
    canvas.drawPath(tail, scarf);

    canvas.restore();
  }

  void _ear(
    Canvas canvas,
    Offset base,
    double tilt,
    double w,
    double h,
    Paint fur,
    Paint outline,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(tilt);
    final ear = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: w * 0.14, height: h * 0.32),
      Radius.circular(w * 0.07),
    );
    canvas.drawRRect(ear, fur);
    canvas.drawRRect(ear, outline);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(0, h * 0.02), width: w * 0.06, height: h * 0.19),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = const Color(0xFFF3B6C0),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RabbitPainter oldDelegate) =>
      oldDelegate.bob != bob || oldDelegate.palette != palette;
}
