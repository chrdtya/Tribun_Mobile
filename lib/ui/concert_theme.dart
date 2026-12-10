import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../data/models.dart';

/// Per-concert colour world derived from the poster palette.
class ConcertTheme {
  ConcertTheme(this.concert)
      : accent = concert.palette[0],
        accent2 = concert.palette[1],
        deep = concert.palette[2];

  final Concert concert;
  final Color accent;
  final Color accent2;
  final Color deep;

  Color get onAccent => accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;

  LinearGradient get gradient => LinearGradient(colors: [accent, accent2]);
}

/// Slowly drifting, blurred colour blobs in the concert palette.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.theme, this.intensity = 1});

  final ConcertTheme theme;
  final double intensity;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _time = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _time.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(painter: _AuroraPainter(widget.theme, _time, widget.intensity), size: Size.infinite),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.theme, this.time, this.intensity) : super(repaint: time);

  final ConcertTheme theme;
  final ValueNotifier<double> time;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF07080C));
    final blobs = [
      _Blob(theme.accent, 0.25, 0.18, 0.55, 0.0),
      _Blob(theme.accent2, 0.78, 0.30, 0.60, 2.1),
      _Blob(theme.deep, 0.50, 0.80, 0.80, 4.2),
      _Blob(theme.accent2, 0.15, 0.70, 0.45, 1.3),
    ];
    for (final b in blobs) {
      final cx = size.width * (b.x + 0.08 * math.sin(t * 0.21 + b.phase));
      final cy = size.height * (b.y + 0.06 * math.cos(t * 0.17 + b.phase));
      final r = size.longestSide * b.radius;
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = RadialGradient(colors: [b.color.withValues(alpha: 0.32 * intensity), b.color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.theme.concert.id != theme.concert.id || old.intensity != intensity;
}

class _Blob {
  const _Blob(this.color, this.x, this.y, this.radius, this.phase);

  final Color color;
  final double x;
  final double y;
  final double radius;
  final double phase;
}
