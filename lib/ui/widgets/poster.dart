import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/models.dart';

/// Generative concert poster (no image assets): gradient orbs + light beams.
class Poster extends StatelessWidget {
  const Poster({super.key, required this.concert, this.radius = 28, this.showTitle = true, this.height});

  final Concert concert;
  final double radius;
  final bool showTitle;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _PosterPainter(concert)),
            if (showTitle)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(concert.genre.toUpperCase(), style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(concert.artist, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.8, height: 1)),
                    const SizedBox(height: 4),
                    Text(concert.tour, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PosterPainter extends CustomPainter {
  _PosterPainter(this.concert);

  final Concert concert;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final p = concert.palette;
    canvas.drawRect(rect, Paint()..color = p[2]);
    final rand = math.Random(concert.id.hashCode);

    // light beams from a stage at the bottom
    final origin = Offset(size.width * (0.3 + rand.nextDouble() * 0.4), size.height * 1.05);
    for (var i = 0; i < 7; i++) {
      final a = -math.pi / 2 + (i - 3) * 0.22 + (rand.nextDouble() - 0.5) * 0.1;
      final len = size.height * 1.3;
      final end = origin + Offset(math.cos(a) * len, math.sin(a) * len);
      final beam = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(end.dx - 26, end.dy)
        ..lineTo(end.dx + 26, end.dy)
        ..close();
      canvas.drawPath(
        beam,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [(i.isEven ? p[0] : p[1]).withValues(alpha: 0.45), Colors.transparent],
          ).createShader(rect)
          ..blendMode = BlendMode.plus,
      );
    }

    // glowing orbs
    for (var i = 0; i < 3; i++) {
      final c = Offset(size.width * rand.nextDouble(), size.height * rand.nextDouble() * 0.7);
      final r = size.shortestSide * (0.35 + rand.nextDouble() * 0.4);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [p[i % 2].withValues(alpha: 0.55), Colors.transparent]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // grain-free vignette for legibility
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65)],
          stops: const [0.35, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_PosterPainter old) => old.concert.id != concert.id;
}
