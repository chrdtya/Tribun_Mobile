import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Apple-Wallet-style card: drag to tilt in 3D, holographic sheen follows
/// the angle, springs back on release and gently idles when untouched.
class TiltCard extends StatefulWidget {
  const TiltCard({super.key, required this.child, this.radius = 28, this.holo = true});

  final Widget child;
  final double radius;
  final bool holo;

  @override
  State<TiltCard> createState() => _TiltCardState();
}

class _TiltCardState extends State<TiltCard> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _time = 0;
  Offset _tilt = Offset.zero; // current (x = rotateY, y = rotateX), radians
  Offset _target = Offset.zero;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) {
      _time = d.inMicroseconds / 1e6;
      final idle = _touching ? Offset.zero : Offset(math.sin(_time * 0.8) * 0.06, math.cos(_time * 0.6) * 0.04);
      final goal = _touching ? _target : idle;
      final next = Offset.lerp(_tilt, goal, _touching ? 0.25 : 0.08)!;
      if ((next - _tilt).distance > 0.0001) setState(() => _tilt = next);
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _update(Offset local, Size size) {
    final dx = (local.dx / size.width - 0.5) * 2; // -1..1
    final dy = (local.dy / size.height - 0.5) * 2;
    _target = Offset(dx.clamp(-1.0, 1.0) * 0.32, -dy.clamp(-1.0, 1.0) * 0.26);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight.isFinite ? c.maxHeight : 600);
      final m = Matrix4.identity()
        ..setEntry(3, 2, 0.0012)
        ..rotateX(_tilt.dy)
        ..rotateY(_tilt.dx);
      final sheenX = _tilt.dx / 0.32; // -1..1
      final sheenY = -_tilt.dy / 0.26;
      return GestureDetector(
        onPanDown: (d) {
          _touching = true;
          _update(d.localPosition, size);
        },
        onPanUpdate: (d) => _update(d.localPosition, size),
        onPanEnd: (_) => _touching = false,
        onPanCancel: () => _touching = false,
        child: Transform(
          alignment: Alignment.center,
          transform: m,
          child: Stack(
            children: [
              widget.child,
              if (widget.holo)
                Positioned.fill(
                  child: IgnorePointer(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(widget.radius),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(-1.2 + sheenX * 0.9, -1 + sheenY * 0.6),
                            end: Alignment(1.2 + sheenX * 0.9, 1 + sheenY * 0.6),
                            colors: [
                              Colors.transparent,
                              const Color(0xFFFF7AD9).withValues(alpha: 0.10),
                              const Color(0xFF7AF0FF).withValues(alpha: 0.14),
                              Colors.white.withValues(alpha: 0.22),
                              const Color(0xFFFFE27A).withValues(alpha: 0.12),
                              Colors.transparent,
                            ],
                            stops: const [0.2, 0.38, 0.48, 0.52, 0.6, 0.8],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}
