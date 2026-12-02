import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/palette.dart';

/// Analog thumb-stick used for left/right movement.
///
/// A stick reads far better than separate arrow keys on a phone: the thumb
/// stays in one place, the direction follows the finger, and the returned value
/// is proportional so the rabbit can walk slowly or sprint. The knob springs
/// back to the centre when released and the whole pad is drawn with a soft
/// shadow so it sits above the game instead of blending into it.
class VirtualJoystick extends StatefulWidget {
  const VirtualJoystick({
    super.key,
    required this.size,
    required this.onChanged,
    this.semanticLabel,
    this.enabled = true,
  });

  /// Diameter of the pad.
  final double size;

  /// Reports the horizontal axis in `-1..1` (0 when the stick is centred).
  final ValueChanged<double> onChanged;

  final String? semanticLabel;
  final bool enabled;

  @override
  State<VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<VirtualJoystick> {
  /// Fraction of the radius the knob may travel.
  static const double _travelRatio = 0.34;

  /// Below this the stick is treated as centred, which stops the rabbit from
  /// creeping when a thumb rests on the pad.
  static const double _deadZone = 0.14;

  int? _pointer;
  Offset _knob = Offset.zero;
  bool _active = false;

  double get _radius => widget.size / 2;
  double get _travel => _radius * _travelRatio;

  void _update(Offset local) {
    final center = Offset(_radius, _radius);
    final delta = local - center;
    final distance = delta.distance;
    final clamped = distance <= _travel
        ? delta
        : delta / distance * _travel; // full deflection past the ring
    final axis = (clamped.dx / _travel).clamp(-1.0, 1.0);
    final reported = axis.abs() < _deadZone ? 0.0 : axis;
    if (clamped != _knob) setState(() => _knob = clamped);
    widget.onChanged(reported);
  }

  void _down(PointerDownEvent event) {
    if (!widget.enabled || _pointer != null) return;
    _pointer = event.pointer;
    if (!_active) {
      _active = true;
      _haptic();
    }
    _update(event.localPosition);
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    _update(event.localPosition);
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    setState(() {
      _knob = Offset.zero;
      _active = false;
    });
    widget.onChanged(0);
  }

  void _haptic() {
    if (kIsWeb) return;
    final app = AppStateScope.of(context);
    if (!app.vibrationOn) return;
    HapticFeedback.selectionClick();
  }

  /// Screen readers and switch control: a tap nudges one step, a long press
  /// keeps walking. Without this the stick has no semantic action at all.
  void _semanticStep(int direction) {
    if (!widget.enabled) return;
    widget.onChanged(direction.toDouble());
    Future<void>.delayed(const Duration(milliseconds: 320), () {
      if (mounted) widget.onChanged(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppStateScope.of(context);
    final palette = CozyPalette.of(app.highContrast);
    final size = widget.size;
    final knobSize = size * 0.46;

    return Semantics(
      label: widget.semanticLabel,
      increasedValue: '→',
      decreasedValue: '←',
      onIncrease: () => _semanticStep(1),
      onDecrease: () => _semanticStep(-1),
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.45,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _down,
          onPointerMove: _move,
          onPointerUp: _release,
          onPointerCancel: _release,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Soft shadow under the whole pad.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: palette.outline.withValues(alpha: 0.38),
                          blurRadius: 32,
                          offset: const Offset(0, 13),
                          spreadRadius: 3,
                        ),
                        BoxShadow(
                          color: palette.outline.withValues(alpha: 0.18),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                      color: palette.cream.withValues(alpha: 0.30),
                    ),
                  ),
                ),
                // Base ring.
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          palette.cream.withValues(alpha: 0.26),
                          palette.cream.withValues(alpha: 0.44),
                        ],
                        stops: const [0.55, 1],
                      ),
                      border: Border.all(
                        color: palette.outline.withValues(alpha: 0.55),
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
                // Direction hints.
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: size * 0.08),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _HintArrow(
                          pointsRight: false,
                          color: palette.outline,
                          size: size * 0.16,
                          faded: !_active,
                        ),
                        _HintArrow(
                          pointsRight: true,
                          color: palette.outline,
                          size: size * 0.16,
                          faded: !_active,
                        ),
                      ],
                    ),
                  ),
                ),
                // Knob.
                Positioned(
                  left: _radius - knobSize / 2 + _knob.dx,
                  top: _radius - knobSize / 2 + _knob.dy,
                  child: AnimatedScale(
                    duration: Duration(milliseconds: _active ? 60 : 160),
                    curve: Curves.easeOut,
                    scale: _active ? 1.0 : 0.94,
                    child: Container(
                      width: knobSize,
                      height: knobSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.lerp(Colors.white, palette.cream, 0.35)!,
                            palette.cream,
                            Color.lerp(palette.cream, palette.outline, 0.16)!,
                          ],
                        ),
                        border: Border.all(
                          color: palette.outline,
                          width: palette.borderWidth + 0.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.outline.withValues(alpha: 0.38),
                            blurRadius: _active ? 9 : 14,
                            offset: Offset(0, _active ? 2 : 6),
                          ),
                          if (!_active)
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.55),
                              blurRadius: 3,
                              offset: const Offset(0, -2),
                            ),
                        ],
                      ),
                      child: Center(
                        child: Container(
                          width: knobSize * 0.34,
                          height: knobSize * 0.34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.primary.withValues(alpha: 0.22),
                          ),
                        ),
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
}

class _HintArrow extends StatelessWidget {
  const _HintArrow({
    required this.pointsRight,
    required this.color,
    required this.size,
    required this.faded,
  });

  final bool pointsRight;
  final Color color;
  final double size;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: faded ? 0.30 : 0.55,
      child: Icon(
        pointsRight ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
        size: size * 1.5,
        color: color,
      ),
    );
  }
}
