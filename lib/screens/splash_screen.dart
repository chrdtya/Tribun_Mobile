import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/theme.dart';
import 'root_shell.dart';

/// Animated intro: a stadium ring draws itself, the wordmark rises in.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2300));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (_, __, ___) => const RootShell(),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(scale: Tween<double>(begin: 1.04, end: 1).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)), child: child),
        ),
      ));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const word = 'TRIBUNE';
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(size: const Size(120, 90), painter: _RingPainter(Curves.easeInOutCubic.transform((t / 0.55).clamp(0.0, 1.0)))),
                const SizedBox(height: 26),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < word.length; i++)
                      Builder(builder: (context) {
                        final lt = ((t - 0.3 - i * 0.05) / 0.3).clamp(0.0, 1.0);
                        final e = Curves.easeOutCubic.transform(lt);
                        return Opacity(
                          opacity: e,
                          child: Transform.translate(
                            offset: Offset(0, (1 - e) * 18),
                            child: Text(word[i], style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 8)),
                          ),
                        );
                      }),
                  ],
                ),
                const SizedBox(height: 10),
                Opacity(
                  opacity: ((t - 0.7) / 0.2).clamp(0.0, 1.0),
                  child: Text('Every seat tells a story', style: T.dim),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final sweep = 2 * math.pi * progress;
    for (var i = 0; i < 3; i++) {
      final rect = Rect.fromCenter(center: c, width: size.width - i * 26, height: size.height - i * 22);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 - i * 1.2
          ..strokeCap = StrokeCap.round
          ..shader = const SweepGradient(colors: [Color(0xFFFF5C8A), Color(0xFF8B6CFF), Color(0xFF2ED3B7), Color(0xFFFF5C8A)])
              .createShader(rect),
      );
    }
    // pitch
    final pitch = Rect.fromCenter(center: c, width: 34 * progress, height: 22 * progress);
    canvas.drawRRect(RRect.fromRectAndRadius(pitch, const Radius.circular(3)), Paint()..color = const Color(0xFF1F6442));
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
