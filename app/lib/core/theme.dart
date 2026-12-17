import 'package:flutter/material.dart';

class C {
  static const bg = Color(0xFF15111F);
  static const surface = Color(0xFF221B33);
  static const surface2 = Color(0xFF2E2546);
  static const pink = Color(0xFFFF3D7F);
  static const yellow = Color(0xFFFFD23F);
  static const cyan = Color(0xFF3DDCFF);
  static const green = Color(0xFF3DFF8F);
  static const red = Color(0xFFFF4D4D);
  static const orange = Color(0xFFFF9F1C);
  static const purple = Color(0xFFB15CFF);
  static const text = Color(0xFFF5F0FF);
  static const muted = Color(0xFFA79BC2);

  static const teamColors = [pink, cyan, yellow, green];
}

const String kDisplayFont = 'LilitaOne';

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.pink,
      brightness: Brightness.dark,
      primary: C.pink,
      secondary: C.yellow,
      surface: C.surface,
    ),
    scaffoldBackgroundColor: C.bg,
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: C.bg,
      foregroundColor: C.text,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontFamily: kDisplayFont, fontSize: 24, color: C.text),
    ),
    textTheme: base.textTheme.apply(bodyColor: C.text, displayColor: C.text),
    cardTheme: CardThemeData(
      color: C.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.pink,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 54),
        textStyle: const TextStyle(fontFamily: kDisplayFont, fontSize: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: C.text,
        minimumSize: const Size(64, 50),
        side: const BorderSide(color: C.surface2, width: 2),
        textStyle: const TextStyle(fontFamily: kDisplayFont, fontSize: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: C.surface,
      selectedColor: C.pink,
      side: const BorderSide(color: C.surface2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.surface2,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    ),
  );
}

TextStyle display(double size, {Color color = C.text}) =>
    TextStyle(fontFamily: kDisplayFont, fontSize: size, color: color, height: 1.1);
