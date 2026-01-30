import 'package:flutter/material.dart';

class AppTheme {
  // Primary Colors
  static const Color primaryYellow = Color(0xFFFFD600);
  static const Color primaryYellowLight = Color(0xFFFFE033);
  static const Color primaryYellowDark = Color(0xFFCCAB00);
  
  // Background & Surface
  static const Color backgroundBlack = Color(0xFF0A0A0A);
  static const Color surfaceDark = Color(0xFF141414);
  static const Color surfaceLight = Color(0xFF1E1E1E);
  static const Color cardBackground = Color(0xFF121212);
  
  // Accent Colors
  static const Color accentCyan = Color(0xFF00E5FF);
  static const Color accentGreen = Color(0xFF00E676);
  static const Color accentRed = Color(0xFFFF5252);
  static const Color accentPurple = Color(0xFFB388FF);
  
  // Status Colors
  static const Color connected = Color(0xFF00C853);
  static const Color disconnected = Color(0xFFFF5252);
  static const Color hosting = Color(0xFFFFAB00);
  
  // Glassmorphism Colors
  static Color glassWhite = Colors.white.withValues(alpha: 0.05);
  static Color glassBorder = Colors.white.withValues(alpha: 0.1);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Vazirmatn',
      scaffoldBackgroundColor: backgroundBlack,
      primaryColor: primaryYellow,
      colorScheme: const ColorScheme.dark(
        primary: primaryYellow,
        onPrimary: Colors.black,
        secondary: accentCyan,
        onSecondary: Colors.black,
        surface: surfaceDark,
        onSurface: Colors.white,
        error: accentRed,
        onError: Colors.white,
      ),
      
      // Card Theme
      cardTheme: const CardThemeData(
        color: cardBackground,
        elevation: 0,
      ),
      
      // Elevated Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryYellow,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      
      // Outlined Button Theme
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryYellow,
          side: const BorderSide(color: primaryYellow, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
      
      // Text Button Theme
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Colors.white70,
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
          ),
        ),
      ),
      
      // Input Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glassWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryYellow, width: 2),
        ),
        labelStyle: const TextStyle(color: Colors.white54, fontFamily: 'Vazirmatn'),
        hintStyle: const TextStyle(color: Colors.white30),
      ),
      
      // Snackbar Theme
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceDark,
        contentTextStyle: const TextStyle(color: Colors.white, fontFamily: 'Vazirmatn'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      
      // Text Theme
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 48, 
          fontWeight: FontWeight.w900, 
          color: Colors.white,
          letterSpacing: 2,
        ),
        displayMedium: TextStyle(
          fontSize: 32, 
          fontWeight: FontWeight.bold, 
          color: Colors.white,
        ),
        displaySmall: TextStyle(
          fontSize: 24, 
          fontWeight: FontWeight.bold, 
          color: Colors.white,
        ),
        headlineLarge: TextStyle(
          fontSize: 20, 
          fontWeight: FontWeight.bold, 
          color: Colors.white,
        ),
        headlineMedium: TextStyle(
          fontSize: 18, 
          fontWeight: FontWeight.w600, 
          color: Colors.white,
        ),
        bodyLarge: TextStyle(
          fontSize: 16, 
          color: Colors.white70,
        ),
        bodyMedium: TextStyle(
          fontSize: 14, 
          color: Colors.white60,
        ),
        bodySmall: TextStyle(
          fontSize: 12, 
          color: Colors.white54,
        ),
        labelLarge: TextStyle(
          fontSize: 14, 
          fontWeight: FontWeight.bold, 
          color: primaryYellow,
          letterSpacing: 1.5,
        ),
      ),
      
      // Icon Theme
      iconTheme: const IconThemeData(
        color: Colors.white70,
        size: 24,
      ),
      
      // Divider Theme
      dividerTheme: DividerThemeData(
        color: glassBorder,
        thickness: 1,
      ),
    );
  }
  
  // Helper method for creating gradient decorations
  static BoxDecoration get glassDecoration => BoxDecoration(
    color: glassWhite,
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: glassBorder),
  );
  
  // Glow Box Shadow
  static List<BoxShadow> glowShadow(Color color, {double blur = 20, double spread = 0}) => [
    BoxShadow(
      color: color.withValues(alpha: 0.4),
      blurRadius: blur,
      spreadRadius: spread,
    ),
  ];
}
