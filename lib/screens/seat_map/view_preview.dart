import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models.dart';

/// Illustrated "view from your seat" toward the stage.
class ViewPreview extends StatelessWidget {
  const ViewPreview({super.key, required this.block, required this.seat, required this.palette, this.size = const Size(300, 170)});

  final Block block;
  final Seat seat;
  final List<Color> palette;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final distance = (block.tier * 0.5 + seat.row / block.rows * 0.5).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: CustomPaint(size: size, painter: _ViewPainter(distance: distance, sector: block.sector, palette: palette, seed: seat.number)),
    );
  }
}

class _ViewPainter extends CustomPainter {
  _ViewPainter({required this.distance, required this.sector, required this.palette, required this.seed});

  final double distance; // 0 near → 1 far
  final int sector;
  final List<Color> palette;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF05060A), Color(0xFF151A24)]).createShader(rect),
    );
    // angle relative to the stage axis → stage shifts sideways
    final side = math.sin(sector * 2 * math.pi / 16 - math.pi);
    final w = size.width * (0.62 - distance * 0.34);
    final h = w * 0.4;
    final cx = size.width / 2 + side * size.width * 0.2;
    final cy = size.height * (0.34 + distance * 0.08);
    final stage = Rect.fromCenter(center: Offset(cx, cy), width: w, height: h);

    // light beams
    for (var i = 0; i < 5; i++) {
      final ox = stage.left + stage.width * (i + 0.5) / 5;
      final beam = Path()
        ..moveTo(ox, stage.top)
        ..lineTo(ox - 30 + i * 15.0, 0)
        ..lineTo(ox - 10 + i * 15.0, 0)
        ..close();
      canvas.drawPath(beam, Paint()..color = palette[i % 2].withValues(alpha: 0.18));
    }
    canvas.drawRect(stage.inflate(8), Paint()
      ..color = palette.first.withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    canvas.drawRect(stage, Paint()..shader = LinearGradient(colors: [palette[0], palette[1]]).createShader(stage));
    // screens left/right of the stage
    for (final dx in [-1.0, 1.0]) {
      final scr = Rect.fromCenter(center: Offset(cx + dx * (w / 2 + w * 0.22), cy - h * 0.1), width: w * 0.3, height: h * 0.7);
      canvas.drawRect(scr, Paint()..color = palette[1].withValues(alpha: 0.7));
    }
    // crowd silhouettes in front
    final rand = math.Random(sector * 31 + seed);
    final crowd = Paint()..color = const Color(0xFF0A0C12);
    for (var i = 0; i < 46; i++) {
      final x = rand.nextDouble() * size.width;
      final y = size.height * (0.72 + rand.nextDouble() * 0.3);
      final r = 6 + rand.nextDouble() * 9;
      canvas.drawCircle(Offset(x, y), r, crowd);
    }
    // phone lights in the crowd
    final lights = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (var i = 0; i < 18; i++) {
      canvas.drawCircle(Offset(rand.nextDouble() * size.width, size.height * (0.55 + rand.nextDouble() * 0.3)), 1.2, lights);
    }
  }

  @override
  bool shouldRepaint(_ViewPainter old) => old.distance != distance || old.sector != sector || old.seed != seed;
}
