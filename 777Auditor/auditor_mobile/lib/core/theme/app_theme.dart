import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Primary & Accent - Exact Match to 777 Seller & Partner Apps
  static const Color primaryColor = Color(0xFF10B981); // Solid Emerald
  static const Color primaryLight = Color(0xFF34D399); // Light Mint
  static const Color primaryDark = Color(0xFF047857);  // Dark Emerald
  static const Color accentColor = Color(0xFF6366F1);  // Indigo Accent

  // 777 Dark Palette (Navy / Slate Deep Canvas)
  static const Color darkBackgroundColor = Color(0xFF020617); // Deeper Black/Navy (#020617)
  static const Color darkSurfaceColor = Color(0xFF0F172A);     // Slate 900 (Clean Card color)
  static const Color darkSurfaceElevated = Color(0xFF1E293B); // Slate 800 (Inner card/input)
  static const Color darkBorderColor = Color(0x1FFFFFFF);     // Ultra-subtle sleek border (12% white)
  static const Color darkBorderSubtle = Color(0x0FFFFFFF);    // Hairline border

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Typography Colors
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color darkTextMuted = Color(0xFF64748B);

  // Backward-compatible aliases for existing screens
  static const Color background = darkBackgroundColor;
  static const Color backgroundLight = darkSurfaceElevated;
  static const Color card = darkSurfaceColor;
  static const Color cardSubtle = darkSurfaceElevated;
  static const Color cardBorder = darkBorderColor;
  static const Color cardBorderGlow = primaryColor;
  static const Color primary = primaryColor;
  static const Color primaryBlue = info;
  static const Color primaryPurple = accentColor;
  static const Color primaryForeground = Colors.white;
  static const Color foreground = darkTextPrimary;
  static const Color foregroundMuted = darkTextSecondary;
  static const Color foregroundDark = darkTextMuted;

  // Seller App Emerald Hero Card Decoration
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

  // Seller App Card Decoration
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
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  // Seller App Pill / Input Decoration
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
      scaffoldBackgroundColor: darkBackgroundColor,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: accentColor,
        surface: darkSurfaceColor,
        error: error,
        onPrimary: Colors.white,
        onSurface: darkTextPrimary,
        outline: darkBorderColor,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        ThemeData.dark().textTheme.apply(
          bodyColor: darkTextPrimary,
          displayColor: darkTextPrimary,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: darkTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        iconTheme: IconThemeData(color: darkTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: darkSurfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: darkBorderColor, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkBorderColor, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkBorderColor, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
        hintStyle: const TextStyle(color: darkTextMuted, fontSize: 14),
        labelStyle: const TextStyle(color: darkTextSecondary, fontSize: 14, fontWeight: FontWeight.w500),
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
          foregroundColor: darkTextPrimary,
          side: const BorderSide(color: darkBorderColor),
          minimumSize: const Size(double.infinity, 56),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
