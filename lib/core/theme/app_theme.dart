import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AuraColors {
  static const Color obsidian = Color(0xFF08080C);
  static const Color auroraIndigo = Color(0xFF1A1A2E);
  static const Color neonCyan = Color(0xFF00E5FF);
  static const Color electricMagenta = Color(0xFFFF00FF);
  static const Color deepPurple = Color(0xFF4A00E0);
  static const Color glassWhite = Color(0x1AFFFFFF);
  static const Color glassBorder = Color(0x33FFFFFF);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA0A0A0);
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AuraColors.obsidian,
      primaryColor: AuraColors.neonCyan,
      
      colorScheme: const ColorScheme.dark(
        primary: AuraColors.neonCyan,
        secondary: AuraColors.electricMagenta,
        surface: AuraColors.auroraIndigo,
        onSurface: AuraColors.textPrimary,
        onPrimary: Colors.black,
        secondaryContainer: AuraColors.deepPurple,
      ),

      textTheme: TextTheme(
        displayLarge: GoogleFonts.outfit(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: AuraColors.textPrimary,
          letterSpacing: -1,
        ),
        displayMedium: GoogleFonts.outfit(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: AuraColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.spaceGrotesk(
          fontSize: 16,
          color: AuraColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.spaceGrotesk(
          fontSize: 14,
          color: AuraColors.textSecondary,
        ),
        labelLarge: GoogleFonts.spaceGrotesk(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AuraColors.textPrimary,
        ),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AuraColors.textPrimary),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: AuraColors.neonCyan,
        unselectedItemColor: Colors.white24,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),

      iconTheme: const IconThemeData(
        color: AuraColors.textPrimary,
        size: 24,
      ),
    );
  }

  // Aura Glass Effect Utility
  static BoxDecoration glassDecoration({
    double blur = 10,
    double opacity = 0.05,
    double borderRadius = 24,
  }) {
    return BoxDecoration(
      color: Colors.white.withAlpha((opacity * 255).round()),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: AuraColors.glassBorder, width: 0.5),
    );
  }

  // Neon Glow Decoration
  static BoxDecoration neonDecoration({
    required Color color,
    double blurRadius = 20,
    double borderRadius = 24,
  }) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: [
        BoxShadow(
          color: color.withAlpha(38), // 38 is ~0.15 * 255
          blurRadius: blurRadius,
          spreadRadius: 1,
        ),
      ],
      border: Border.all(color: color.withAlpha(102), width: 1.5), // 102 is 0.4 * 255
    );
  }
}
