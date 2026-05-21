import 'package:flutter/material.dart';

class AwtoCrosshairOverlay extends CustomPainter {
  final Offset? pointerPosition;
  final double alpha;

  AwtoCrosshairOverlay({
    required this.pointerPosition,
    required this.alpha,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (pointerPosition == null) return;

    final x = pointerPosition!.dx;
    final y = pointerPosition!.dy;
    final alphaInt = (alpha * 255).toInt();

    // Full cursor lines (KiCad style)
    final linePaint = Paint()
      ..color = Color.fromARGB(alphaInt, 255, 100, 100)
      ..strokeWidth = 1.5;

    // Draw vertical line
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);

    // Draw horizontal line
    canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);

    // 45-degree alignment lines (lighter, 30% opacity)
    final diagAlpha = (alpha * 0.3 * 255).toInt();
    final diagPaint = Paint()
      ..color = Color.fromARGB(diagAlpha, 255, 100, 100)
      ..strokeWidth = 1.0;

    // Calculate diagonal line endpoints
    final maxDist = size.width + size.height;
    final dx = maxDist / 1.414; // sqrt(2)
    final dy = maxDist / 1.414;

    // Top-left to bottom-right
    canvas.drawLine(
      Offset(x - dx, y - dy),
      Offset(x + dx, y + dy),
      diagPaint,
    );

    // Top-right to bottom-left
    canvas.drawLine(
      Offset(x + dx, y - dy),
      Offset(x - dx, y + dy),
      diagPaint,
    );

    // Draw center dot
    final dotPaint = Paint()
      ..color = Color.fromARGB(alphaInt, 255, 100, 100)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(pointerPosition!, 4, dotPaint);

    // Coordinate labels at cursor position (KiCad style)
    final textPainter = TextPainter(
      text: TextSpan(
        text: '${x.toInt()}, ${y.toInt()}',
        style: TextStyle(
          color: Color.fromARGB(alphaInt, 100, 200, 100),
          fontSize: 11,
          fontFamily: 'Courier New',
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    // Position label above cursor with slight offset
    final labelOffset = Offset(x + 8, y - 16);
    if (labelOffset.dx + textPainter.width < size.width &&
        labelOffset.dy > 0) {
      textPainter.paint(canvas, labelOffset);
    }
  }

  @override
  bool shouldRepaint(AwtoCrosshairOverlay oldDelegate) {
    return oldDelegate.pointerPosition != pointerPosition || oldDelegate.alpha != alpha;
  }
}
