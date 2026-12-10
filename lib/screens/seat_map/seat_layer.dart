import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/stadium.dart';
import 'seat_projection.dart';
import 'venue_scene.dart';

/// Perspective seats + flying selection dots, painted over the stadium.
class SeatLayerPainter extends CustomPainter {
  SeatLayerPainter({
    required this.scene,
    required this.region,
    required this.block,
    required this.taken,
    required this.selected,
    required this.color,
    required this.flyTarget,
  }) : super(repaint: scene);

  final VenueScene scene;
  final Rect region;
  final Block? block;
  final Set<String> taken;
  final Set<String> selected;
  final Color color;
  final Offset flyTarget;

  static const _taken = Color(0xFF2B303B);

  @override
  void paint(Canvas canvas, Size size) {
    final b = block;
    final vis = scene.seatsVisible;
    if (b != null && vis > 0.001) {
      _seats(canvas, b, vis);
    }
    _flyers(canvas);
  }

  void _seats(Canvas canvas, Block b, double vis) {
    final proj = SeatProjection(region: region, block: b, zoom: scene.seatZoom, pan: scene.seatPan);
    final t = scene.time;
    final intro = scene.seatsIntro;

    // "stage this way" glow at the top of the region
    final glowRect = Rect.fromCenter(center: Offset(region.center.dx, region.top + 8), width: region.width * 0.7, height: 18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(glowRect, const Radius.circular(9)),
      Paint()
        ..shader = LinearGradient(colors: [
          color.withValues(alpha: 0),
          color.withValues(alpha: 0.45 * vis),
          color.withValues(alpha: 0),
        ]).createShader(glowRect),
    );
    final tp = TextPainter(
      text: TextSpan(
        text: 'STAGE THIS WAY',
        style: TextStyle(color: Colors.white.withValues(alpha: 0.85 * vis), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.4),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, glowRect.center - Offset(tp.width / 2, tp.height / 2));

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, region.top + 20, region.right, region.bottom + 40));

    final rows = b.rows;
    final free = Paint()..color = color;
    final takenPaint = Paint()..color = _taken;
    final white = Paint()..color = Colors.white;

    // paint far rows first so near rows overlap them
    final order = List<int>.generate(proj.seats.length, (i) => i)
      ..sort((x, y) => proj.seats[x].row.compareTo(proj.seats[y].row));

    for (final i in order) {
      final s = proj.seats[i];
      // row-by-row wave: front rows (near the stage) arrive first
      final delay = s.row / rows * 0.55 + (s.number % 3) * 0.012;
      final a = ((intro - delay) / 0.4).clamp(0.0, 1.0);
      if (a <= 0) continue;
      final ease = Curves.easeOutBack.transform(a);

      final w = proj.widths[i];
      var c = proj.centers[i] + Offset(0, (1 - ease) * -28);
      final isSel = selected.contains(s.id);
      final isTaken = taken.contains(s.id);

      var scale = 1.0;
      if (isSel) {
        final since = t - (scene.selectedAt[s.id] ?? t);
        final lift = Curves.easeOutBack.transform((since / 0.35).clamp(0.0, 1.0));
        c = c + Offset(0, -w * 0.35 * lift);
        scale = 1 + 0.28 * lift;
        canvas.drawCircle(
          c,
          w * 1.1 * scale,
          Paint()
            ..color = color.withValues(alpha: 0.55 * lift)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.6),
        );
      }

      final sw = w * scale;
      final sh = sw * 0.78;
      final seatRect = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: sw, height: sh), Radius.circular(sw * 0.26));
      final backRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c + Offset(0, -sh * 0.62), width: sw, height: sh * 0.28),
        Radius.circular(sw * 0.12),
      );
      final paint = isSel ? white : (isTaken ? takenPaint : free);
      final alpha = a * vis * (isTaken ? 0.9 : 1);
      if (alpha < 1) {
        canvas.saveLayer(seatRect.outerRect.inflate(sh), Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
      }
      canvas.drawRRect(seatRect, paint);
      canvas.drawRRect(backRect, paint);
      if (!isSel && !isTaken) {
        // tiny highlight on top edge for depth
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(seatRect.left + sw * 0.15, seatRect.top + 1, sw * 0.7, math.max(1.0, sh * 0.12)), const Radius.circular(1)),
          Paint()..color = Colors.white.withValues(alpha: 0.25),
        );
      }
      if (isSel && sw > 12) {
        final check = Path()
          ..moveTo(c.dx - sw * 0.2, c.dy)
          ..lineTo(c.dx - sw * 0.05, c.dy + sh * 0.18)
          ..lineTo(c.dx + sw * 0.24, c.dy - sh * 0.2);
        canvas.drawPath(
          check,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.5, sw * 0.1)
            ..strokeCap = StrokeCap.round
            ..color = Colors.black,
        );
      }
      if (alpha < 1) canvas.restore();
    }
    canvas.restore();

    // row letters along the left edge of each row
    if (intro > 0.9) {
      final firstOfRow = <int, int>{};
      for (var i = 0; i < proj.seats.length; i++) {
        firstOfRow.putIfAbsent(proj.seats[i].row, () => i);
      }
      for (final e in firstOfRow.entries) {
        final p = proj.centers[e.value] - Offset(proj.widths[e.value] * 1.4, 0);
        if (p.dy < region.top + 20 || p.dx < 4) continue;
        final lp = TextPainter(
          text: TextSpan(
            text: Stadium.seatLayout(b)[e.value].rowLetter,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.4 * vis), fontSize: (proj.widths[e.value] * 0.55).clamp(7.0, 12.0), fontWeight: FontWeight.w600),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        lp.paint(canvas, p - Offset(lp.width / 2, lp.height / 2));
      }
    }
  }

  void _flyers(Canvas canvas) {
    const dur = 0.55;
    for (final f in scene.flyers) {
      final p = ((scene.time - f.startedAt) / dur).clamp(0.0, 1.0);
      if (p >= 1) continue;
      final e = Curves.easeInCubic.transform(p);
      // quadratic bezier with a control point above the path → arcing flight
      final ctrl = Offset((f.from.dx + flyTarget.dx) / 2, math.min(f.from.dy, flyTarget.dy) - 120);
      final a = Offset.lerp(f.from, ctrl, e)!;
      final b = Offset.lerp(ctrl, flyTarget, e)!;
      final pos = Offset.lerp(a, b, e)!;
      final r = 9 * (1 - 0.6 * e);
      canvas.drawCircle(pos, r * 2.2, Paint()
        ..color = f.color.withValues(alpha: 0.5 * (1 - e))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      canvas.drawCircle(pos, r, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(SeatLayerPainter old) =>
      old.block != block || old.region != region || old.selected.length != selected.length || old.taken.length != taken.length || old.color != color;
}
