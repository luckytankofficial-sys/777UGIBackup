import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme_controller.dart';

class AppTheme {
  // Brand Emerald & Accent
  static const Color primaryColor = Color(0xFF10B981); // Emerald
  static const Color primaryLight = Color(0xFF34D399); // Mint
  static const Color primaryDark = Color(0xFF047857);  // Dark Emerald
  static const Color accentIndigo = Color(0xFF6366F1); // Indigo
  static const Color adminGold = Color(0xFFF59E0B);    // Gold for Admin Desk
  static const Color settleBlue = Color(0xFF38BDF8);   // Cyan/Blue for Settlement Desk

  // Raw Dark Colors
  static const Color rawDarkBg = Color(0xFF020617);
  static const Color rawDarkSurface = Color(0xFF0F172A);
  static const Color rawDarkElevated = Color(0xFF1E293B);
  static const Color rawDarkBorder = Color(0x1FFFFFFF);
  static const Color rawDarkTextPrimary = Color(0xFFF8FAFC);
  static const Color rawDarkTextSecondary = Color(0xFF94A3B8);
  static const Color rawDarkTextMuted = Color(0xFF64748B);

  // Raw Light Colors
  static const Color rawLightBg = Color(0xFFF8FAFC);
  static const Color rawLightSurface = Color(0xFFFFFFFF);
  static const Color rawLightElevated = Color(0xFFF1F5F9);
  static const Color rawLightBorder = Color(0xFFE2E8F0);
  static const Color rawLightTextPrimary = Color(0xFF0F172A);
  static const Color rawLightTextSecondary = Color(0xFF334155);
  static const Color rawLightTextMuted = Color(0xFF64748B);

  // Dynamic Theme Getters
  static bool get isDark => ThemeController.isDark;
  static Color get backgroundColor => isDark ? rawDarkBg : rawLightBg;
  static Color get surfaceColor => isDark ? rawDarkSurface : rawLightSurface;
  static Color get surfaceElevated => isDark ? rawDarkElevated : rawLightElevated;
  static Color get borderColor => isDark ? rawDarkBorder : rawLightBorder;
  static Color get textPrimary => isDark ? rawDarkTextPrimary : rawLightTextPrimary;
  static Color get textSecondary => isDark ? rawDarkTextSecondary : rawLightTextSecondary;
  static Color get textMuted => isDark ? rawDarkTextMuted : rawLightTextMuted;

  // WhatsApp-style Message Bubbles
  static Color get outgoingBubble => isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5);
  static Color get outgoingBubbleText => isDark ? const Color(0xFFECFDF5) : const Color(0xFF064E3B);
  static Color get incomingBubble => isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFFFF);
  static Color get incomingBubbleText => isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);

  static BoxDecoration cardDecoration({Color? bgColor, Color? bColor, double radius = 16}) {
    return BoxDecoration(
      color: bgColor ?? surfaceColor,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: bColor ?? borderColor, width: 1),
      boxShadow: [
        BoxShadow(
          color: isDark ? Colors.black.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.04),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: rawDarkBg,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: primaryLight,
        surface: rawDarkSurface,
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
        backgroundColor: rawDarkBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: rawDarkTextPrimary, fontSize: 19, fontWeight: FontWeight.bold),
        iconTheme: IconThemeData(color: rawDarkTextPrimary),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: rawLightBg,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: primaryLight,
        surface: rawLightSurface,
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
        backgroundColor: rawLightBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: rawLightTextPrimary, fontSize: 19, fontWeight: FontWeight.bold),
        iconTheme: IconThemeData(color: rawLightTextPrimary),
      ),
    );
  }
}

