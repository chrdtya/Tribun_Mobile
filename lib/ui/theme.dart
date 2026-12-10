import 'package:flutter/material.dart';

/// Palette & typography. Dark, premium, Apple-like.
class AppColors {
  static const bg = Color(0xFF0A0C11);
  static const surface = Color(0xFF141821);
  static const surfaceHigh = Color(0xFF1C212C);
  static const line = Color(0x1FFFFFFF);
  static const text = Color(0xFFF5F6F8);
  static const textDim = Color(0xFF9AA1AE);
  static const accent = Color(0xFFB79CFF);
  static const success = Color(0xFF34D399);
  static const danger = Color(0xFFFF6B6B);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      surface: AppColors.surface,
      onSurface: AppColors.text,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    }),
  );
}

/// Filled, borderless text field style.
InputDecoration fieldDecoration(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surfaceHigh,
      hintStyle: const TextStyle(color: AppColors.textDim),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );

/// Text styles used across the app.
class T {
  static const display = TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -0.8, height: 1.05);
  static const title = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4);
  static const headline = TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.2);
  static const body = TextStyle(fontSize: 15, color: AppColors.text, height: 1.4);
  static const dim = TextStyle(fontSize: 13, color: AppColors.textDim, height: 1.35);
  static const label = TextStyle(fontSize: 11, color: AppColors.textDim, letterSpacing: 1.4, fontWeight: FontWeight.w600);
}

/// "Rp 1.250.000"
String rupiah(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write('.');
  }
  return 'Rp $buf';
}
