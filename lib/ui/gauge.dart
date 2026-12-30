import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../state/tuner.dart';

/// Colour of a string in tune, readable on the light and dark surfaces.
Color inTuneColor(Brightness brightness) => brightness == Brightness.dark
    ? const Color(0xFF7BDC8B)
    : const Color(0xFF1B7F37);

/// Half dial from -50 to +50 cents. The needle glides from one reading to
/// the next, and rests in the middle, faded, when nothing is played.
class TunerGauge extends StatelessWidget {
  const TunerGauge({
    super.key,
    required this.cents,
    required this.inTune,
    required this.held,
    required this.glide,
  });

  /// Null when nothing is played.
  final double? cents;

  final bool inTune;

  /// The sound is over: the needle stays, faded.
  final bool held;

  /// Time from one reading to the next.
  final Duration glide;

  static const range = 50.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final value = cents;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: (value ?? 0).clamp(-range, range)),
      duration: glide,
      builder: (context, position, _) => CustomPaint(
        size: Size.infinite,
        painter: _GaugePainter(
          cents: position,
          active: value != null && !held,
          inTune: inTune,
          tick: scheme.onSurfaceVariant,
          track: scheme.surfaceContainerHighest,
          needle: scheme.primary,
          good: inTuneColor(scheme.brightness),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.cents,
    required this.active,
    required this.inTune,
    required this.tick,
    required this.track,
    required this.needle,
    required this.good,
  });

  final double cents;
  final bool active;
  final bool inTune;
  final Color tick;
  final Color track;
  final Color needle;
  final Color good;

  /// Angle between the middle of the dial and each end.
  static const _spread = math.pi * 0.36;

  /// From straight up, clockwise.
  static double _angle(double cents) => cents / TunerGauge.range * _spread;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    // The largest dial that fits, both ways.
    final radius = math.min(
      (size.width - stroke) / 2 / math.sin(_spread),
      size.height - stroke,
    );
    if (radius <= stroke) return;
    final center = Offset(size.width / 2, radius + stroke / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);
    Offset at(double cents, double r) =>
        center + Offset(math.sin(_angle(cents)), -math.cos(_angle(cents))) * r;

    void arc(double from, double to, Color color) => canvas.drawArc(
          rect,
          _angle(from) - math.pi / 2,
          _angle(to) - _angle(from),
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..color = color,
        );
    arc(-TunerGauge.range, TunerGauge.range, track);
    arc(-Reading.tolerance, Reading.tolerance,
        inTune ? good : good.withValues(alpha: 0.45));

    for (var c = -50; c <= 50; c += 10) {
      final long = c % 50 == 0;
      canvas.drawLine(
        at(c.toDouble(), radius - stroke),
        at(c.toDouble(), radius - stroke - (long ? 14 : 8)),
        Paint()
          ..strokeWidth = long ? 2.5 : 1.5
          ..strokeCap = StrokeCap.round
          ..color = tick,
      );
    }

    final color = !active ? tick.withValues(alpha: 0.35) : (inTune ? good : needle);
    canvas
      ..drawLine(
        center,
        at(cents, radius - stroke - 18),
        Paint()
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..color = color,
      )
      ..drawCircle(center, 9, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.cents != cents ||
      old.active != active ||
      old.inTune != inTune ||
      old.needle != needle ||
      old.track != track;
}
