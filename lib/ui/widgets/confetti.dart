import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// One-shot confetti burst from the top of the screen.
class Confetti extends StatefulWidget {
  const Confetti({super.key, required this.colors, this.count = 140, this.duration = const Duration(milliseconds: 3200)});

  final List<Color> colors;
  final int count;
  final Duration duration;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _Piece {
  _Piece(math.Random r, this.color)
      : x = r.nextDouble(),
        vx = (r.nextDouble() - 0.5) * 0.5,
        vy = 0.15 + r.nextDouble() * 0.45,
        spin = (r.nextDouble() - 0.5) * 14,
        size = 5 + r.nextDouble() * 6,
        delay = r.nextDouble() * 0.35;

  final double x, vx, vy, spin, size, delay;
  final Color color;
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _t = ValueNotifier(0);
  late final List<_Piece> _pieces;

  @override
  void initState() {
    super.initState();
    final r = math.Random(42);
    _pieces = List.generate(widget.count, (i) => _Piece(r, widget.colors[i % widget.colors.length]));
    _ticker = createTicker((d) {
      final t = d.inMicroseconds / widget.duration.inMicroseconds;
      _t.value = t;
      if (t >= 1) _ticker.stop();
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: CustomPaint(size: Size.infinite, painter: _ConfettiPainter(_pieces, _t)));
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t) : super(repaint: t);

  final List<_Piece> pieces;
  final ValueNotifier<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final time = t.value * 3.2; // seconds
    if (t.value >= 1) return;
    for (final p in pieces) {
      final lt = time - p.delay;
      if (lt <= 0) continue;
      final x = (p.x + p.vx * lt) * size.width + math.sin(lt * 3 + p.spin) * 14;
      final y = -20 + (p.vy * lt + 0.35 * lt * lt) * size.height;
      if (y > size.height + 20) continue;
      final fade = (1 - t.value).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(lt * p.spin);
      final flip = math.cos(lt * p.spin * 0.7).abs();
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5 * (0.3 + flip)),
        Paint()..color = p.color.withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}
