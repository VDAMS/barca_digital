import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Paleta "Nano Banana" - Premium Dark & Neon
  static const Color backgroundDark = Color(0xFF0F172A); // Slate 900
  static const Color surfaceDark = Color(0xFF1E293B); // Slate 800
  static const Color surfaceGlass =
      Color(0xCC1E293B); // Slate 800 con opacidad para Glassmorphism

  // Acentos Neón
  static const Color neonBlue = Color(0xFF0EA5E9); // Sky 500 - Electric Blue
  static const Color neonPurple = Color(0xFFD946EF); // Fuchsia 500
  static const Color neonGreen = Color(0xFF10B981); // Emerald 500
  static const Color neonOrange = Color(0xFFF97316); // Orange 500
  static const Color accentOrange = neonOrange; // Alias for compatibility

  // Compatibilidad
  static const Color primaryBlue = neonBlue;
  static const Color errorRed = Color(0xFFEF4444);
  static const Color textWhite = Color(0xFFF8FAFC); // Slate 50
  static const Color textGrey = Color(0xFF94A3B8); // Slate 400

  // Degradados Premium
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [neonBlue, Color(0xFF2563EB)], // Sky to Blue
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purpleGradient = LinearGradient(
    colors: [Color(0xFFE879F9), neonPurple], // Pink to Fuchsia
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF0F172A), // Slate 900
      Color(0xFF020617), // Slate 950
    ],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF0F172A), // Slate 900
      Color(0xFF1E293B), // Slate 800
    ],
  );

  // Paleta Light
  static const Color backgroundLight =
      Color(0xFFF1F5F9); // Slate 100 (Más oscuro para contraste)
  static const Color surfaceLight = Color(0xFFFFFFFF); // White
  static const Color textDark = Color(0xFF0F172A); // Slate 900

  // ... (Keep existing constants)

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: backgroundLight,
      primaryColor: neonBlue,
      colorScheme: const ColorScheme.light(
        primary: neonBlue,
        secondary: neonPurple,
        tertiary: neonGreen,
        surface: surfaceLight,
        error: errorRed,
        onPrimary: Colors.white,
        onSurface: textDark,
      ),
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme).apply(
        bodyColor: textDark,
        displayColor: textDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: textGrey),
        titleTextStyle: TextStyle(
            color: textDark, fontSize: 24, fontWeight: FontWeight.bold),
      ),
      cardTheme: CardThemeData(
        color: surfaceLight,
        elevation: 2, // Sombra suave para profundidad
        shadowColor: Colors.black.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: textGrey.withValues(alpha: 0.1), width: 1),
        ),
      ),
      inputDecorationTheme: _inputDecorationTheme(surfaceLight, textGrey),
      elevatedButtonTheme: _elevatedButtonTheme(),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundDark,
      primaryColor: neonBlue,
      colorScheme: const ColorScheme.dark(
        primary: neonBlue,
        secondary: neonPurple,
        tertiary: neonGreen,
        surface: surfaceDark,
        error: errorRed,
        onPrimary: Colors.white,
        onSurface: textWhite,
      ),
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: textWhite,
        displayColor: textWhite,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: textGrey),
        titleTextStyle: TextStyle(
            color: textWhite, fontSize: 24, fontWeight: FontWeight.bold),
      ),
      cardTheme: CardThemeData(
        color: surfaceDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: textGrey.withValues(alpha: 0.1), width: 1),
        ),
      ),
      inputDecorationTheme: _inputDecorationTheme(surfaceDark, textGrey),
      elevatedButtonTheme: _elevatedButtonTheme(),
    );
  }

  static InputDecorationTheme _inputDecorationTheme(Color fill, Color hint) {
    return InputDecorationTheme(
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: hint.withValues(alpha: 0.1))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: neonBlue, width: 2)),
      hintStyle: TextStyle(color: hint.withValues(alpha: 0.5)),
    );
  }

  static ElevatedButtonThemeData _elevatedButtonTheme() {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: neonBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
      ).copyWith(
        shadowColor: WidgetStateProperty.all(neonBlue.withValues(alpha: 0.4)),
        elevation: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.hovered)) return 8;
          return 0;
        }),
      ),
    );
  }
}
