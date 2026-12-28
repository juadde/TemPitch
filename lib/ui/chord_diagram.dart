import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../music/chords.dart';

/// The neck seen from the front, lowest string on the left: dots where to
/// press, with the number of the finger, circles for the open strings and
/// crosses for the silent ones.
class ChordDiagram extends StatelessWidget {
  const ChordDiagram({
    super.key,
    required this.voicing,
    required this.width,
    this.stringNames,
  });

  final Voicing voicing;
  final double width;

  /// Written under the strings, when there is room.
  final List<String>? stringNames;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: voicing.frets.map((fret) => fret ?? 'x').join(' '),
      child: CustomPaint(
        size: Size(width, width * (stringNames == null ? 1.15 : 1.25)),
        painter: _DiagramPainter(
          voicing: voicing,
          stringNames: stringNames,
          line: colors.onSurfaceVariant,
          dot: colors.primary,
          onDot: colors.onPrimary,
          font: DefaultTextStyle.of(context).style.fontFamily,
        ),
      ),
    );
  }
}

class _DiagramPainter extends CustomPainter {
  _DiagramPainter({
    required this.voicing,
    required this.stringNames,
    required this.line,
    required this.dot,
    required this.onDot,
    required this.font,
  });

  final Voicing voicing;
  final List<String>? stringNames;
  final Color line;
  final Color dot;
  final Color onDot;
  final String? font;

  @override
  void paint(Canvas canvas, Size size) {
    final strings = voicing.frets.length;
    // From the nut when the hand is close to it.
    final first = voicing.highest <= 4 ? 1 : voicing.lowest;
    final rows = math.max(4, voicing.highest - first + 1);

    final side = size.width * 0.14;
    final top = size.width * 0.16;
    final bottom = stringNames == null ? size.width * 0.03 : size.width * 0.14;
    final board =
        Rect.fromLTRB(side, top, size.width - side, size.height - bottom);
    final column = board.width / (strings - 1);
    final row = board.height / rows;
    final radius = math.min(column, row) * 0.42;
    double x(int string) => board.left + column * string;
    double y(int fret) => board.top + row * (fret - first + 0.5);

    final thin = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, size.width / 160);
    for (var i = 0; i < strings; i++) {
      canvas.drawLine(Offset(x(i), board.top), Offset(x(i), board.bottom), thin);
    }
    for (var i = 0; i <= rows; i++) {
      final height = board.top + row * i;
      canvas.drawLine(
          Offset(board.left, height), Offset(board.right, height), thin);
    }
    if (first == 1) {
      final nut = size.width / 40;
      canvas.drawRect(
        Rect.fromLTRB(board.left - thin.strokeWidth / 2, board.top - nut,
            board.right + thin.strokeWidth / 2, board.top),
        Paint()..color = line,
      );
    } else {
      _write(canvas, '$first', Offset(side * 0.42, y(first)), side * 0.75, line);
    }

    final fill = Paint()..color = dot;
    if (voicing.barre case (final from, final to)?) {
      canvas.drawRRect(
        RRect.fromLTRBR(x(from) - radius, y(voicing.lowest) - radius,
            x(to) + radius, y(voicing.lowest) + radius, Radius.circular(radius)),
        fill,
      );
    }
    final mark = math.min(radius, top * 0.26);
    for (final (i, fret) in voicing.frets.indexed) {
      final above = Offset(x(i), top * 0.48);
      if (fret == null) {
        final d = Offset(mark, mark) * 0.8;
        canvas
          ..drawLine(above - d, above + d, thin)
          ..drawLine(
              above + Offset(-d.dx, d.dy), above + Offset(d.dx, -d.dy), thin);
      } else if (fret == 0) {
        canvas.drawCircle(above, mark, thin);
      } else {
        final center = Offset(x(i), y(fret));
        canvas.drawCircle(center, radius, fill);
        _write(canvas, '${voicing.fingers[i]}', center, radius * 1.4, onDot);
      }
      if (stringNames case final names?) {
        _write(canvas, names[i], Offset(x(i), size.height - bottom * 0.4),
            size.width * 0.06, line);
      }
    }
  }

  void _write(
    Canvas canvas,
    String text,
    Offset center,
    double size,
    Color color,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          height: 1,
          fontFamily: font,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter
      ..paint(canvas, center - painter.size.center(Offset.zero))
      ..dispose();
  }

  @override
  bool shouldRepaint(_DiagramPainter old) =>
      old.voicing != voicing ||
      old.line != line ||
      old.dot != dot ||
      old.onDot != onDot ||
      old.font != font ||
      old.stringNames?.join(' ') != stringNames?.join(' ');
}
