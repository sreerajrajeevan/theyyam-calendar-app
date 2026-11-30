import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'data/models.dart';

/// Night-time kavu palette: deep maroon dark, vermilion, turmeric gold.
/// Real photographs carry the colour; the UI stays dark and quiet around them.
class TC {
  static const bg = Color(0xFF0C0405);
  static const surface = Color(0xFF180A0B);
  static const surface2 = Color(0xFF23100F);
  static const line = Color(0xFF3A1D1B);
  static const text = Color(0xFFF7ECDF);
  static const muted = Color(0xFFB79D92);
  static const red = Color(0xFFE2301F);
  static const redDeep = Color(0xFF8E0E14);
  static const gold = Color(0xFFF0B24A);
  static const turmeric = Color(0xFFF7C948);
  static const saffron = Color(0xFFEF6A22);

  // Kept for widgets shared with the older light design.
  static const cream = bg;
  static const paper = surface;
  static const ink = text;
  static const maroon = Color(0xFF3A0508);
  static const night = Color(0xFF1C0305);
  static const redBright = Color(0xFFFF4A2E);
  static const white = Color(0xFFFFF8F0);
  static const sand = surface2;

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B0306), Color(0xFF7D0A12), Color(0xFFB8121B)],
  );

  static const fadeDown = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0x660C0405), Color(0xF20C0405)],
    stops: [0.35, 0.7, 1],
  );
}

TextStyle displayFont(Lang lang, {double size = 24, Color color = TC.text, FontWeight? weight}) {
  switch (lang) {
    case Lang.ml:
      return GoogleFonts.notoSerifMalayalam(
          fontSize: size * 0.9, color: color, fontWeight: weight ?? FontWeight.w800, height: 1.2);
    case Lang.hi:
      return GoogleFonts.yatraOne(fontSize: size, color: color, height: 1.15);
    case Lang.en:
      return GoogleFonts.cinzel(fontSize: size * 0.92, color: color, fontWeight: weight ?? FontWeight.w700, height: 1.12);
  }
}

ThemeData buildTheme(Lang lang) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: TC.red,
      brightness: Brightness.dark,
      primary: TC.red,
      secondary: TC.gold,
      surface: TC.bg,
    ),
    scaffoldBackgroundColor: TC.bg,
  );
  final body = lang == Lang.ml
      ? GoogleFonts.notoSansMalayalamTextTheme(base.textTheme)
      : GoogleFonts.interTextTheme(base.textTheme);
  return base.copyWith(
    textTheme: body.apply(bodyColor: TC.text, displayColor: TC.text),
    splashFactory: InkRipple.splashFactory,
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: TC.surface2,
      contentTextStyle: TextStyle(color: TC.text),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: TC.surface),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
    }),
  );
}
