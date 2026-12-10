import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'pressable.dart';

/// Frosted glass panel.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 24, this.opacity = 0.62});

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: opacity),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Primary pill button with springy press. Colour follows the concert theme.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailing,
    this.trailingWidget,
    this.color,
    this.foreground,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? trailing;
  final Widget? trailingWidget;
  final Color? color;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final bg = color ?? Colors.white;
    final fg = foreground ?? Colors.black;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: enabled ? 1 : 0.35,
      child: Pressable(
        onTap: onPressed,
        scale: 0.96,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            boxShadow: enabled && color != null ? [BoxShadow(color: bg.withValues(alpha: 0.45), blurRadius: 24, offset: const Offset(0, 8))] : null,
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: fg),
            child: Row(
              children: [
                Expanded(
                  child: Text(label, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                if (trailingWidget != null) trailingWidget!,
                if (trailingWidget == null && trailing != null)
                  Text(trailing!, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded, color: fg, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Step 2 of 4 · Choose a block" with progress dashes.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.step, required this.title, this.subtitle});

  final int step;
  final String title;
  final String? subtitle;

  static const labels = ['Stand', 'Block', 'Seat', 'Pay'];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      height: 3,
                      decoration: BoxDecoration(
                        color: i < step ? Colors.white : Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(labels[i], style: T.label.copyWith(fontSize: 10, color: i < step ? Colors.white : AppColors.textDim)),
                  ],
                ),
              ),
              if (i < 3) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Text('Step $step of 4 · $title', style: T.headline),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: T.dim),
        ],
      ],
    );
  }
}

class CategoryDot extends StatelessWidget {
  const CategoryDot({super.key, required this.color, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(size / 3), boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 8)]),
    );
  }
}

/// Round frosted icon button used in top bars.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.88,
      child: Glass(
        padding: const EdgeInsets.all(10),
        radius: 22,
        child: Icon(icon, size: 20, color: Colors.white),
      ),
    );
  }
}
