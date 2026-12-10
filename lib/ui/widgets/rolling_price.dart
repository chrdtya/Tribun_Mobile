import 'package:flutter/material.dart';

import '../theme.dart';

/// Odometer-style Rupiah: each digit rolls when the value changes.
class RollingPrice extends StatelessWidget {
  const RollingPrice({super.key, required this.value, required this.style});

  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final text = rupiah(value);
    final chars = text.split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < chars.length; i++)
          _Digit(
            // key by position from the right so digits keep their slot when length changes
            key: ValueKey('d${chars.length - i}'),
            char: chars[i],
            style: style,
          ),
      ],
    );
  }
}

class _Digit extends StatelessWidget {
  const _Digit({super.key, required this.char, required this.style});

  final String char;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final isDigit = RegExp(r'\d').hasMatch(char);
    if (!isDigit) return Text(char, style: style);
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final incoming = child.key == ValueKey(char);
          final begin = incoming ? const Offset(0, 1) : const Offset(0, -1);
          return SlideTransition(
            position: Tween<Offset>(begin: begin, end: Offset.zero).animate(anim),
            child: FadeTransition(opacity: anim, child: child),
          );
        },
        layoutBuilder: (current, previous) => Stack(alignment: Alignment.center, children: [...previous, if (current != null) current]),
        child: Text(char, key: ValueKey(char), style: style.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
      ),
    );
  }
}
