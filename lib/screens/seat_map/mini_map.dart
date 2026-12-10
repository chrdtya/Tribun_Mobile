import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/stadium.dart';

/// Top-down mini stadium that shows which block you are in.
class MiniMap extends StatelessWidget {
  const MiniMap({super.key, required this.block, required this.color});

  final Block block;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(96, 76), painter: _MiniMapPainter(block, color));
  }
}

class _MiniMapPainter extends CustomPainter {
  _MiniMapPainter(this.block, this.color);

  final Block block;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 240, size.height / 190);
    final c = size.center(Offset.zero);
    Offset p(Offset v) => c + v * s;

    Path sector(Size eIn, Size eOut, int sector) {
      final t = Stadium.sectorAngle(sector);
      final t0 = t - Stadium.sectorSweep / 2 + 0.03;
      final t1 = t + Stadium.sectorSweep / 2 - 0.03;
      final pts = <Offset>[];
      for (var i = 0; i <= 6; i++) {
        pts.add(p(Stadium.onEllipse(eIn, t0 + (t1 - t0) * i / 6)));
      }
      for (var i = 6; i >= 0; i--) {
        pts.add(p(Stadium.onEllipse(eOut, t0 + (t1 - t0) * i / 6)));
      }
      return Path()..addPolygon(pts, true);
    }

    final base = Paint()..color = Colors.white.withValues(alpha: 0.14);
    for (var i = 0; i < Stadium.sectorCount; i++) {
      canvas.drawPath(sector(Stadium.inner, Stadium.mid, i), base);
      canvas.drawPath(sector(Stadium.mid, Stadium.outer, i), base);
    }
    // pitch + stage
    final pitch = Rect.fromPoints(p(Stadium.pitch.topLeft), p(Stadium.pitch.bottomRight));
    canvas.drawRect(pitch, Paint()..color = const Color(0xFF1F6442));
    final stage = Rect.fromPoints(p(Stadium.stage.topLeft), p(Stadium.stage.bottomRight));
    canvas.drawRect(stage, Paint()..color = Colors.white.withValues(alpha: 0.8));

    // you are here
    final here = block.tier == 0 ? sector(Stadium.inner, Stadium.mid, block.sector) : sector(Stadium.mid, Stadium.outer, block.sector);
    canvas.drawPath(here, Paint()
      ..color = color.withValues(alpha: 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawPath(here, Paint()..color = color);
    // sight line to the stage
    final from = p(Stadium.blockCenter(block));
    final to = stage.center;
    canvas.drawLine(from, to, Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(_MiniMapPainter old) => old.block.id != block.id || old.color != color;
}
