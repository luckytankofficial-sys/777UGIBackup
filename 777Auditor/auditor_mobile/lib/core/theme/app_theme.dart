import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme_controller.dart';

class AppTheme {
  // Primary & Accent - Exact Match to 777 Seller & Partner Apps
  static const Color primaryColor = Color(0xFF10B981); // Solid Emerald
  static const Color primaryLight = Color(0xFF34D399); // Light Mint
  static const Color primaryDark = Color(0xFF047857);  // Dark Emerald
  static const Color accentColor = Color(0xFF6366F1);  // Indigo Accent

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Dark Palette Raw Constants
  static const Color rawDarkBackground = Color(0xFF020617);
  static const Color rawDarkSurface = Color(0xFF0F172A);
  static const Color rawDarkSurfaceElevated = Color(0xFF1E293B);
  static const Color rawDarkBorder = Color(0x1FFFFFFF);
  static const Color rawDarkBorderSubtle = Color(0x0FFFFFFF);
  static const Color rawDarkTextPrimary = Color(0xFFF8FAFC);
  static const Color rawDarkTextSecondary = Color(0xFF94A3B8);
  static const Color rawDarkTextMuted = Color(0xFF64748B);

  // Light Palette Raw Constants (Carefully balanced for zero color-blending issues)
  static const Color rawLightBackground = Color(0xFFF8FAFC);     // Soft clean slate canvas
  static const Color rawLightSurface = Color(0xFFFFFFFF);        // Crisp white card surface
  static const Color rawLightSurfaceElevated = Color(0xFFF1F5F9); // Inner card/input background
  static const Color rawLightBorder = Color(0xFFE2E8F0);        // 1px Slate 200 border
  static const Color rawLightBorderSubtle = Color(0xFFCBD5E1);  // Subtle divider
  static const Color rawLightTextPrimary = Color(0xFF0F172A);   // Deep Slate 900 (High contrast)
  static const Color rawLightTextSecondary = Color(0xFF334155); // Slate 700 (Subtitles)
  static const Color rawLightTextMuted = Color(0xFF64748B);     // Slate 500 (Captions/hints)

  // Dynamic Theme Helpers (Seamlessly switch based on current ThemeMode)
  static bool get isDark => ThemeController.isDark;

  static Color get darkBackgroundColor => isDark ? rawDarkBackground : rawLightBackground;
  static Color get darkSurfaceColor => isDark ? rawDarkSurface : rawLightSurface;
  static Color get darkSurfaceElevated => isDark ? rawDarkSurfaceElevated : rawLightSurfaceElevated;
  static Color get darkBorderColor => isDark ? rawDarkBorder : rawLightBorder;
  static Color get darkBorderSubtle => isDark ? rawDarkBorderSubtle : rawLightBorderSubtle;

  static Color get darkTextPrimary => isDark ? rawDarkTextPrimary : rawLightTextPrimary;
  static Color get darkTextSecondary => isDark ? rawDarkTextSecondary : rawLightTextSecondary;
  static Color get darkTextMuted => isDark ? rawDarkTextMuted : rawLightTextMuted;

  // Backward-compatible aliases
  static Color get background => darkBackgroundColor;
  static Color get backgroundLight => darkSurfaceElevated;
  static Color get card => darkSurfaceColor;
  static Color get cardSubtle => darkSurfaceElevated;
  static Color get cardBorder => darkBorderColor;
  static const Color cardBorderGlow = primaryColor;
  static const Color primary = primaryColor;
  static const Color primaryBlue = info;
  static const Color primaryPurple = accentColor;
  static const Color primaryForeground = Colors.white;
  static Color get foreground => darkTextPrimary;
  static Color get foregroundMuted => darkTextSecondary;
  static Color get foregroundDark => darkTextMuted;

  // Seller App Emerald Hero Card Decoration (Always vibrant Emerald Gradient with crisp white text)
  static BoxDecoration heroCardDecoration({
    BorderRadiusGeometry? borderRadius,
  }) {
    return BoxDecoration(
      gradient: const LinearGradient(
        colors: [
          Color(0xFF10B981),
          Color(0xFF047857),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: borderRadius ?? BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: primaryColor.withValues(alpha: 0.35),
          blurRadius: 20,
          offset: const Offset(0, 10),
        ),
      ],
    );
  }

  // Card Decoration (Adapts smoothly to Light & Dark)
  static BoxDecoration cardDecoration({
    Color? bgColor,
    Color? borderColor,
    BorderRadiusGeometry? borderRadius,
  }) {
    return BoxDecoration(
      color: bgColor ?? darkSurfaceColor,
      borderRadius: borderRadius ?? BorderRadius.circular(20),
      border: Border.all(
        color: borderColor ?? darkBorderColor,
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: isDark ? Colors.black.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.05),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // Pill / Input Decoration
  static BoxDecoration pillDecoration({
    Color? bgColor,
    Color? borderColor,
    bool isActive = false,
  }) {
    return BoxDecoration(
      color: bgColor ?? (isActive ? primaryColor.withValues(alpha: 0.15) : darkSurfaceElevated),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: isActive ? primaryColor : (borderColor ?? darkBorderColor),
        width: isActive ? 1.5 : 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: rawDarkBackground,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: accentColor,
        surface: rawDarkSurface,
        error: error,
        onPrimary: Colors.white,
        onSurface: rawDarkTextPrimary,
        outline: rawDarkBorder,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.dark().textTheme.apply(
          bodyColor: rawDarkTextPrimary,
          displayColor: rawDarkTextPrimary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: rawDarkBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: rawDarkTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        iconTheme: IconThemeData(color: rawDarkTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: rawDarkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: rawDarkBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: rawDarkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: rawDarkBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: rawDarkBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        hintStyle: const TextStyle(color: rawDarkTextMuted, fontSize: 14),
        labelStyle: const TextStyle(color: rawDarkTextSecondary, fontSize: 14, fontWeight: FontWeight.w500),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: rawDarkTextPrimary,
          side: const BorderSide(color: rawDarkBorder),
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: rawLightBackground,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: accentColor,
        surface: rawLightSurface,
        error: error,
        onPrimary: Colors.white,
        onSurface: rawLightTextPrimary,
        outline: rawLightBorder,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.light().textTheme.apply(
          bodyColor: rawLightTextPrimary,
          displayColor: rawLightTextPrimary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: rawLightBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: rawLightTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        iconTheme: IconThemeData(color: rawLightTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: rawLightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: rawLightBorder, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: rawLightSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: rawLightBorder, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: rawLightBorder, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        hintStyle: const TextStyle(color: rawLightTextMuted, fontSize: 14),
        labelStyle: const TextStyle(color: rawLightTextSecondary, fontSize: 14, fontWeight: FontWeight.w500),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: rawLightTextPrimary,
          side: const BorderSide(color: rawLightBorder),
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
