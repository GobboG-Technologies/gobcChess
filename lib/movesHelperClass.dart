import 'dart:math';
import 'dart:ui';
import 'package:chess/chess.dart' as chess_lib hide Color;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ArrowPainter extends CustomPainter {
  final Offset from;
  final Offset to;

  ArrowPainter({required this.from, required this.to, required MaterialColor color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(from, to, paint);

    // arrow head
    final arrowHead = Paint()
      ..color = Colors.green
      ..style = PaintingStyle.fill;

    final angle = atan2(to.dy - from.dy, to.dx - from.dx);

    final arrowSize = 12.0;

    final path = Path();
    path.moveTo(to.dx, to.dy);
    path.lineTo(
        to.dx - arrowSize * cos(angle + pi / 6),
        to.dy - arrowSize * sin(angle + pi / 6));
    path.lineTo(
        to.dx - arrowSize * cos(angle - pi / 6),
        to.dy - arrowSize * sin(angle - pi / 6));
    path.close();
    canvas.drawPath(path, arrowHead);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
