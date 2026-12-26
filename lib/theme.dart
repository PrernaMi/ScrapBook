import 'package:flutter/material.dart';

/// Brand palette. Everything is derived from the charcoal primary (#1B1C1E).
class C {
  static const bg = Color(0xFF1B1C1E); // primary brand colour
  static const surface = Color(0xFF242528);
  static const surface2 = Color(0xFF2E2F33);
  static const line = Color(0xFF3B3C41);
  static const text = Color(0xFFF3F1EC);
  static const muted = Color(0xFF9C9DA3);
  static const accent = Color(0xFFEDE4D3); // warm paper white, used for actions
  static const gold = Color(0xFFD1B27A);
  static const danger = Color(0xFFE5766B);
}

ThemeData appTheme() {
  const scheme = ColorScheme.dark(
    primary: C.accent,
    onPrimary: C.bg,
    secondary: C.gold,
    onSecondary: C.bg,
    surface: C.bg,
    onSurface: C.text,
    error: C.danger,
    outline: C.line,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: C.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      foregroundColor: C.text,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: C.text),
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.2, color: C.text),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: C.text),
      bodyMedium: TextStyle(fontSize: 14, color: C.text),
      bodySmall: TextStyle(fontSize: 12, color: C.muted),
      labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: C.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.accent,
        foregroundColor: C.bg,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: C.accent)),
    iconTheme: const IconThemeData(color: C.text),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: C.surface2,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.surface2,
      contentTextStyle: const TextStyle(color: C.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.surface2,
      hintStyle: const TextStyle(color: C.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: C.accent,
      thumbColor: C.accent,
      inactiveTrackColor: C.line,
    ),
  );
}
