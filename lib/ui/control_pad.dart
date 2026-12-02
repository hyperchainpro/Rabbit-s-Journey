import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/palette.dart';

/// Shape drawn inside a [ControlPadButton].
enum PadGlyph { left, right, jump, bolt }

/// Colour scheme of a [ControlPadButton].
enum PadTone { move, jump, dash }

/// Chunky, gamepad-style touch button.
///
/// The button is built from a dark "base plate" plus a face that travels down
/// when pressed, so it reads as a physical key instead of a flat circle. It
/// listens to raw pointer events (not taps) because the movement keys must stay
/// held for as long as the finger is down.
class ControlPadButton extends StatefulWidget {
  const ControlPadButton({
    super.key,
    required this.glyph,
    required this.size,
    this.tone = PadTone.move,
    this.semanticLabel,
    this.onDown,
    this.onUp,
    this.enabled = true,
  });

  final PadGlyph glyph;
  final double size;
  final PadTone tone;
  final String? semanticLabel;
  final VoidCallback? onDown;
  final VoidCallback? onUp;
  final bool enabled;

  @override
  State<ControlPadButton> createState() => _ControlPadButtonState();
}

class _ControlPadButtonState extends State<ControlPadButton> {
  bool _pressed = false;

  void _down() {
    if (!widget.enabled) return;
    setState(() => _pressed = true);
    _haptic();
    widget.onDown?.call();
  }

  void _up() {
    final wasPressed = _pressed;
    if (wasPressed) setState(() => _pressed = false);
    widget.onUp?.call();
  }

  /// Screen-reader / keyboard activation: press the key, then release it a
  /// moment later so a single tap produces one step (or a full jump). Without
  /// this the button has no semantic action at all and assistive tech cannot
  /// use the controls.
  void _semanticTap() {
    if (!widget.enabled) return;
    widget.onDown?.call();
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      if (mounted) widget.onUp?.call();
    });
  }

  /// Short tactile tick on real devices; web has no haptics channel.
  void _haptic() {
    if (kIsWeb) return;
    final app = AppStateScope.of(context);
    if (!app.vibrationOn) return;
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final palette = CozyPalette.of(app.highContrast);
    final size = widget.size;
    final pressed = _pressed && widget.enabled;
    final depth = size * 0.09;
    final radius = widget.tone == PadTone.jump ? size / 2 : size * 0.33;

    final gradient = switch (widget.tone) {
      PadTone.move => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _tint(palette.cream, 0.35),
            palette.cream,
            _shade(palette.cream, 0.08)
          ],
        ),
      PadTone.jump => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _tint(palette.primary, 0.3),
            palette.primary,
            palette.primaryDark,
          ],
        ),
      PadTone.dash => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _tint(palette.accent, 0.35),
            palette.accent,
            _shade(palette.accent, 0.22),
          ],
        ),
    };
    final glyphColor =
        widget.tone == PadTone.move ? palette.ink : palette.cream;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      onTap: widget.enabled ? _semanticTap : null,
      child: Opacity(
        alwaysIncludeSemantics: true,
        opacity: widget.enabled ? 1 : 0.45,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _down(),
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: SizedBox(
            width: size,
            height: size + depth,
            child: Stack(
              children: [
                // Base plate: the dark edge the face sits on.
                Positioned(
                  left: 0,
                  right: 0,
                  top: depth,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.outline,
                      borderRadius: BorderRadius.circular(radius + 2),
                      // Soft contact shadow so the key floats above the scene.
                      boxShadow: [
                        BoxShadow(
                          color: palette.outline.withValues(alpha: 0.36),
                          blurRadius: 28,
                          spreadRadius: 2,
                          offset: const Offset(0, 11),
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 80),
                  curve: Curves.easeOut,
                  left: 0,
                  right: 0,
                  height: size,
                  top: pressed ? depth - 1.5 : 0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: gradient,
                      borderRadius: BorderRadius.circular(radius),
                      border: Border.all(
                        color: palette.outline,
                        width: palette.borderWidth + 1,
                      ),
                      boxShadow: pressed
                          ? null
                          : [
                              BoxShadow(
                                color: palette.outline.withValues(alpha: 0.30),
                                blurRadius: 18,
                                offset: const Offset(0, 7),
                              ),
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.35),
                                blurRadius: 4,
                                offset: const Offset(0, -1),
                              ),
                            ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(size * 0.1),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Glossy top light gives the face a rounded feel.
                          Align(
                            alignment: const Alignment(0, -0.72),
                            child: FractionallySizedBox(
                              widthFactor: 0.62,
                              heightFactor: 0.34,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(
                                    alpha: widget.tone == PadTone.move
                                        ? 0.55
                                        : 0.3,
                                  ),
                                  borderRadius: BorderRadius.all(
                                    Radius.elliptical(size, size * 0.5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          CustomPaint(
                            painter: _PadGlyphPainter(
                              glyph: widget.glyph,
                              color: pressed
                                  ? Color.lerp(
                                      glyphColor, palette.outline, 0.35)!
                                  : glyphColor,
                              width: size * 0.13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _tint(Color color, double amount) =>
      Color.lerp(color, Colors.white, amount) ?? color;

  static Color _shade(Color color, double amount) =>
      Color.lerp(color, Colors.black, amount) ?? color;
}

class _PadGlyphPainter extends CustomPainter {
  const _PadGlyphPainter({
    required this.glyph,
    required this.color,
    required this.width,
  });

  final PadGlyph glyph;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (glyph) {
      case PadGlyph.left:
      case PadGlyph.right:
        final direction = glyph == PadGlyph.left ? -1.0 : 1.0;
        final path = Path()
          ..moveTo(w * (0.5 - direction * 0.15), h * 0.24)
          ..lineTo(w * (0.5 + direction * 0.15), h * 0.5)
          ..lineTo(w * (0.5 - direction * 0.15), h * 0.76);
        canvas.drawPath(path, stroke);
      case PadGlyph.jump:
        canvas.drawLine(
            Offset(w * 0.5, h * 0.22), Offset(w * 0.5, h * 0.82), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.26, h * 0.45)
            ..lineTo(w * 0.5, h * 0.21)
            ..lineTo(w * 0.74, h * 0.45),
          stroke,
        );
      case PadGlyph.bolt:
        final path = Path()
          ..moveTo(w * 0.58, h * 0.12)
          ..lineTo(w * 0.3, h * 0.56)
          ..lineTo(w * 0.48, h * 0.56)
          ..lineTo(w * 0.42, h * 0.88)
          ..lineTo(w * 0.72, h * 0.42)
          ..lineTo(w * 0.53, h * 0.42)
          ..close();
        canvas.drawPath(path, Paint()..color = color);
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = width * 0.35
            ..strokeJoin = StrokeJoin.round,
        );
    }
  }

  @override
  bool shouldRepaint(_PadGlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph ||
      oldDelegate.color != color ||
      oldDelegate.width != width;
}
