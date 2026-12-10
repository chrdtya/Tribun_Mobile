import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/models.dart';
import '../../data/stadium.dart';
import 'stadium_layout.dart';
import 'venue_scene.dart';

enum MapMode { stand, block }

/// Night-time isometric stadium with live lighting. Pure vector.
/// Re-projected every frame through [VenueScene.camera].
class StadiumPainter extends CustomPainter {
  StadiumPainter({required this.scene}) : super(repaint: scene);

  final VenueScene scene;

  static const _ground = Color(0xFF0D1016);
  static const _plaza = Color(0xFF151A22);
  static const _concrete = Color(0xFF232935);
  static const _concreteDark = Color(0xFF1A1F29);
  static const _pitchA = Color(0xFF1C5A3C);
  static const _pitchB = Color(0xFF1F6442);

  Concert get concert => scene.concert;

  bool get _hasSelection => scene.stand != null || scene.floor != null;

  @override
  void paint(Canvas canvas, Size size) {
    final l = StadiumLayout(size, scene.camera);
    scene.layout = l; // reused by hit-testing
    final t = scene.time;
    final pulse = 0.5 + 0.5 * math.sin(t * 2.6);
    final stageColor = concert.palette.first;
    final stageColor2 = concert.palette[1];

    _sky(canvas, size, l, t);

    // ── surroundings ───────────────────────────────────────────────────
    canvas.drawPath(l.ground, Paint()..color = _ground);
    canvas.drawPath(l.plaza, Paint()..color = _plaza);
    _trees(canvas, l);

    // ── pitch ──────────────────────────────────────────────────────────
    canvas.drawPath(l.pitch, Paint()..color = _pitchA);
    final stripe = Paint()..color = _pitchB;
    for (final s in l.pitchStripes) {
      canvas.drawPath(s, stripe);
    }
    canvas.drawPath(
      l.pitchLines,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = Colors.white.withValues(alpha: 0.22),
    );

    // stage light wash on the pitch
    final washCenter = l.p(Stadium.stage.right + 18, 0, 0);
    final washR = l.k * 46;
    canvas.drawCircle(
      washCenter,
      washR,
      Paint()
        ..shader = RadialGradient(colors: [
          stageColor.withValues(alpha: 0.26 + 0.14 * pulse),
          stageColor2.withValues(alpha: 0.10),
          Colors.transparent,
        ], stops: const [0, 0.45, 1])
            .createShader(Rect.fromCircle(center: washCenter, radius: washR)),
    );

    // ── floor zones + shimmering crowd ─────────────────────────────────
    for (final f in Stadium.floorZones) {
      final cat = Stadium.category(f.categoryId);
      final selected = scene.floor == f.id;
      final dim = _hasSelection && !selected;
      final path = l.floorPath[f.id]!;
      canvas.drawPath(path, Paint()..color = cat.color.withValues(alpha: dim ? 0.10 : (selected ? 0.55 : 0.30)));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 1.6 : 0.8
          ..color = selected ? Colors.white : cat.color.withValues(alpha: dim ? 0.25 : 0.8),
      );
      _crowd(canvas, l, f, dim ? 0.3 : 1, t);
    }

    // ── stage ──────────────────────────────────────────────────────────
    canvas.drawPath(l.stageSide, Paint()..color = const Color(0xFF0B0C10));
    canvas.drawPath(l.stageFront, Paint()..color = const Color(0xFF111319));
    final stageBounds = l.stageTop.getBounds();
    canvas.drawPath(
      l.stageTop,
      Paint()..shader = LinearGradient(colors: [stageColor, stageColor2]).createShader(stageBounds),
    );
    canvas.drawRect(
      stageBounds.inflate(l.k * 6),
      Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, l.k * 8)
        ..color = stageColor.withValues(alpha: 0.25 + 0.2 * pulse),
    );

    // blocked sectors behind the stage
    for (final path in l.blockedPaths) {
      canvas.drawPath(path, Paint()..color = _concreteDark);
    }

    // ── seating bowl (back to front) ───────────────────────────────────
    for (final b in l.paintOrder) {
      _drawBlock(canvas, l, b);
    }

    // ── sweeping spotlights from the stage ─────────────────────────────
    _spotlights(canvas, l, t, stageColor, stageColor2);

    // ── floodlights ────────────────────────────────────────────────────
    for (var i = 0; i < l.masts.length; i++) {
      final mast = l.masts[i];
      final flicker = 0.75 + 0.25 * math.sin(t * 1.3 + i * 1.7);
      canvas.drawLine(mast.base, mast.top, Paint()
        ..color = const Color(0xFF3A4150)
        ..strokeWidth = math.max(1.0, l.k * 0.8));
      canvas.drawCircle(mast.top, l.k * 7, Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, l.k * 5)
        ..color = const Color(0xFFFFF4D6).withValues(alpha: 0.45 * flicker));
      canvas.drawCircle(mast.top, l.k * 1.4, Paint()..color = const Color(0xFFFFF8E8));
    }

    _label(canvas, 'STAGE', l.p(Stadium.stage.center.dx, Stadium.stage.center.dy, Stadium.stageHeight + 6), Colors.white, l.k * 4.2);

    // ── side labels (overview only) ────────────────────────────────────
    if (scene.mode == MapMode.stand && !_hasSelection && scene.seatsVisible < 0.01) {
      const labels = {'NORTH': 3 * math.pi / 2, 'SOUTH': math.pi / 2, 'EAST': 0.0};
      for (final e in labels.entries) {
        final pos = l.pv(Stadium.onEllipse(const Size(124, 100), e.value), 0);
        _label(canvas, e.key, pos, Colors.white.withValues(alpha: 0.55), l.k * 3.6);
      }
    }

    // dim the stadium while the seat layer is up
    if (scene.seatsVisible > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.10 * scene.seatsVisible),
              Colors.black.withValues(alpha: 0.78 * scene.seatsVisible),
            ],
            stops: const [0.25, 0.55],
          ).createShader(Offset.zero & size),
      );
    }
  }

  // Stars + distant city lights: move slower than the stadium (parallax).
  void _sky(Canvas canvas, Size size, StadiumLayout l, double t) {
    final shift = Offset(-scene.camera.focus.dx * l.baseK * 0.25, -scene.camera.focus.dy * l.baseK * 0.12) +
        Offset(scene.camera.theta * size.width * 0.15, 0);
    final rand = math.Random(3);
    final pts = <Offset>[];
    final pts2 = <Offset>[];
    for (var i = 0; i < 90; i++) {
      final x = (rand.nextDouble() * size.width * 1.6 + shift.dx) % (size.width * 1.6) - size.width * 0.3;
      final y = (rand.nextDouble() * size.height * 0.45 + shift.dy) % (size.height * 0.45);
      (i % 3 == 0 ? pts2 : pts).add(Offset(x, y));
    }
    final tw = 0.5 + 0.5 * math.sin(t * 1.7);
    canvas.drawPoints(ui.PointMode.points, pts, Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round);
    canvas.drawPoints(ui.PointMode.points, pts2, Paint()
      ..color = Colors.white.withValues(alpha: 0.2 + 0.4 * tw)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round);
  }

  void _spotlights(Canvas canvas, StadiumLayout l, double t, Color c1, Color c2) {
    final s = Stadium.stage;
    for (var i = 0; i < 4; i++) {
      final oy = s.top + (i + 0.5) * s.height / 4;
      final origin = l.p(s.right - 2, oy, Stadium.stageHeight + 3);
      final sweep = math.sin(t * (0.45 + i * 0.12) + i * 1.9) * 0.75;
      final angle = sweep + (i - 1.5) * 0.18;
      const reach = 120.0;
      final ex = s.right + math.cos(angle) * reach;
      final ey = oy + math.sin(angle) * reach;
      const spread = 0.09;
      final a = l.p(s.right + math.cos(angle - spread) * reach, oy + math.sin(angle - spread) * reach, 2);
      final b = l.p(s.right + math.cos(angle + spread) * reach, oy + math.sin(angle + spread) * reach, 2);
      final end = l.p(ex, ey, 2);
      final beam = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..close();
      final color = i.isEven ? c1 : c2;
      canvas.drawPath(
        beam,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.linear(origin, end, [color.withValues(alpha: 0.32), color.withValues(alpha: 0)]),
      );
    }
  }

  void _drawBlock(Canvas canvas, StadiumLayout l, Block b) {
    final stand = Stadium.stand(b.standId);
    final cat = Stadium.category(stand.categoryId);
    final inStand = scene.stand == b.standId;
    final isSelectedBlock = scene.block == b.id;
    final avail = scene.availability[b.id] ?? 1.0;
    final soldOut = avail < 0.02;
    final mode = scene.mode;

    double alpha;
    if (mode == MapMode.block) {
      alpha = inStand ? (isSelectedBlock ? 1.0 : 0.75) : 0.14;
    } else {
      alpha = _hasSelection ? (inStand ? 1.0 : 0.22) : 0.85;
    }
    var color = soldOut ? const Color(0xFF3A3F4A) : cat.color;
    if (mode == MapMode.block && inStand && !isSelectedBlock) {
      color = Color.lerp(const Color(0xFF3A3F4A), cat.color, 0.35 + avail * 0.65)!;
    }

    final riser = l.blockRiser[b.id];
    if (riser != null) canvas.drawPath(riser, Paint()..color = _concreteDark);

    // outer wall first, so the seating surface always sits on top of it
    final facade = l.blockFacade[b.id];
    if (facade != null) {
      final bounds = facade.getBounds();
      canvas.drawPath(facade, Paint()..color = const Color(0xFF2A303C));
      canvas.drawPath(
        facade,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [concert.palette.first.withValues(alpha: 0.35), Colors.transparent],
            stops: const [0, 0.25],
          ).createShader(bounds),
      );
    }

    final top = l.blockTop[b.id]!;
    canvas.drawPath(top, Paint()..color = _concrete);
    canvas.drawPath(top, Paint()..color = color.withValues(alpha: alpha * 0.9));

    final rowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, l.k * 0.35)
      ..color = Colors.black.withValues(alpha: 0.28 * alpha + 0.05);
    for (final row in l.blockRows[b.id]!) {
      canvas.drawPath(Path()..addPolygon(row, false), rowPaint);
    }

    final highlight = isSelectedBlock || (mode == MapMode.stand && inStand);
    if (highlight) {
      // breathing outline
      final breathe = 0.6 + 0.4 * math.sin(scene.time * 3);
      canvas.drawPath(
        top,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.0, l.k * 1.2)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, l.k * 1.2)
          ..color = cat.color.withValues(alpha: 0.7 * breathe),
      );
      canvas.drawPath(
        top,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, l.k * 0.5)
          ..color = Colors.white,
      );
    } else if (mode == MapMode.block && inStand) {
      canvas.drawPath(
        top,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.45),
      );
    }

    if (mode == MapMode.block && inStand && scene.seatsVisible < 0.05) {
      _label(canvas, '${b.number}', l.blockCentroid[b.id]!, Colors.white, l.k * 3.4);
    }
  }

  void _crowd(Canvas canvas, StadiumLayout l, FloorZone f, double alpha, double t) {
    final rand = math.Random(f.id.hashCode);
    final r = f.rect.deflate(2);
    final count = (f.rect.width * f.rect.height / 14).round();
    final groups = [<Offset>[], <Offset>[], <Offset>[]];
    for (var i = 0; i < count; i++) {
      final x = r.left + rand.nextDouble() * r.width;
      final y = r.top + rand.nextDouble() * r.height;
      groups[i % 3].add(l.p(x, y, 0.6));
    }
    for (var g = 0; g < 3; g++) {
      final shimmer = 0.5 + 0.5 * math.sin(t * 3.1 + g * 2.1);
      canvas.drawPoints(
        ui.PointMode.points,
        groups[g],
        Paint()
          ..color = Colors.white.withValues(alpha: alpha * (0.15 + 0.35 * shimmer))
          ..strokeWidth = math.max(0.9, l.k * 0.7)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _trees(Canvas canvas, StadiumLayout l) {
    final rand = math.Random(7);
    final dark = Paint()..color = const Color(0xFF13241B);
    final light = Paint()..color = const Color(0xFF1B3426);
    for (var i = 0; i < 70; i++) {
      final a = rand.nextDouble() * math.pi * 2;
      final rr = 1.0 + rand.nextDouble() * 0.14;
      final c = l.pv(Stadium.onEllipse(Size(136 * rr, 112 * rr), a), 0);
      final radius = l.k * (2.4 + rand.nextDouble() * 2.2);
      canvas.drawCircle(c, radius, dark);
      canvas.drawCircle(c.translate(-radius * 0.25, -radius * 0.3), radius * 0.6, light);
    }
  }

  void _label(Canvas canvas, String text, Offset at, Color color, double fontSize) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize.clamp(7.0, 16.0), fontWeight: FontWeight.w700, letterSpacing: 1.6),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(StadiumPainter old) => old.scene != scene;
}
