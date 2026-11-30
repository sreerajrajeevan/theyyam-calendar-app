import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'data/models.dart';

class TC {
  static const red = Color(0xFFB8121B);
  static const redBright = Color(0xFFD7261E);
  static const redDeep = Color(0xFF7D0A12);
  static const maroon = Color(0xFF3A0508);
  static const night = Color(0xFF1C0305);
  static const gold = Color(0xFFEBA53A);
  static const turmeric = Color(0xFFF4C430);
  static const saffron = Color(0xFFE8641E);
  static const cream = Color(0xFFFBF4EA);
  static const sand = Color(0xFFF3E6D3);
  static const paper = Color(0xFFFFFCF7);
  static const ink = Color(0xFF2A1212);
  static const muted = Color(0xFF8C6F69);
  static const line = Color(0xFFEBDCCB);
  static const white = Color(0xFFFFF8F0);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B0306), Color(0xFF7D0A12), Color(0xFFB8121B)],
  );
}

TextStyle displayFont(Lang lang, {double size = 24, Color color = TC.ink, FontWeight? weight}) {
  switch (lang) {
    case Lang.ml:
      return GoogleFonts.notoSerifMalayalam(
          fontSize: size * 0.92, color: color, fontWeight: weight ?? FontWeight.w800, height: 1.25);
    case Lang.hi:
      return GoogleFonts.rozhaOne(fontSize: size, color: color, height: 1.2);
    case Lang.en:
      return GoogleFonts.rozhaOne(fontSize: size, color: color, height: 1.15);
  }
}

ThemeData buildTheme(Lang lang) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: TC.red,
      primary: TC.red,
      secondary: TC.gold,
      surface: TC.cream,
    ),
    scaffoldBackgroundColor: TC.cream,
  );
  final body = lang == Lang.ml
      ? GoogleFonts.notoSansMalayalamTextTheme(base.textTheme)
      : GoogleFonts.poppinsTextTheme(base.textTheme);
  return base.copyWith(
    textTheme: body.apply(bodyColor: TC.ink, displayColor: TC.ink),
    splashFactory: InkRipple.splashFactory,
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: TC.maroon,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}
