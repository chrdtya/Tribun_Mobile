import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Decorative QR-style code (demo only — not a scannable QR).
class FauxQr extends StatelessWidget {
  const FauxQr({super.key, required this.data, this.size = 180});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _QrPainter(data));
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);

  final String data;
  static const n = 25;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / n;
    final dark = Paint()..color = Colors.black;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(cell)), Paint()..color = Colors.white);
    final rand = math.Random(data.hashCode);

    bool inFinder(int x, int y) => (x < 8 && y < 8) || (x >= n - 8 && y < 8) || (x < 8 && y >= n - 8);

    for (var y = 1; y < n - 1; y++) {
      for (var x = 1; x < n - 1; x++) {
        if (inFinder(x, y)) continue;
        if (rand.nextDouble() < 0.48) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x * cell, y * cell, cell, cell).deflate(cell * 0.06), Radius.circular(cell * 0.25)),
            dark,
          );
        }
      }
    }
    for (final o in [const Offset(1, 1), Offset(n - 8.0, 1), Offset(1, n - 8.0)]) {
      final outer = Rect.fromLTWH(o.dx * cell, o.dy * cell, cell * 7, cell * 7);
      canvas.drawRRect(RRect.fromRectAndRadius(outer, Radius.circular(cell * 1.6)), dark);
      canvas.drawRRect(RRect.fromRectAndRadius(outer.deflate(cell), Radius.circular(cell * 1.1)), Paint()..color = Colors.white);
      canvas.drawRRect(RRect.fromRectAndRadius(outer.deflate(cell * 2), Radius.circular(cell * 0.8)), dark);
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}
