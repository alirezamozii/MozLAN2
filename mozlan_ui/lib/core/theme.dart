import 'package:flutter/material.dart';

class MozStyles {
  // Industrial Palette
  static const Color electricYellow = Color(0xFFFFD600);
  static const Color matteBlack = Color(0xFF101010);
  static const Color darkGraphite = Color(0xFF1E1E1E);
  static const Color dangerRed = Color(0xFFFF3D00);
  static const Color successGreen = Color(0xFF00E676);

  // Text Styles (Vazir)
  static const String fontFamily = 'Vazir';
}

class MozTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: MozStyles.electricYellow,
      scaffoldBackgroundColor: MozStyles.matteBlack,
      fontFamily: MozStyles.fontFamily,
      
      colorScheme: const ColorScheme.dark(
        primary: MozStyles.electricYellow,
        secondary: MozStyles.electricYellow,
        surface: MozStyles.darkGraphite,
        error: MozStyles.dangerRed,
        onPrimary: Colors.black, // Text on Yellow
        onSurface: Colors.white,
      ),

      // Industrial Button Theme
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MozStyles.electricYellow,
          foregroundColor: Colors.black, // Text Color
          elevation: 0,
          shape: const BeveledRectangleBorder(), // Industrial sharp edges
          textStyle: const TextStyle(
            fontFamily: MozStyles.fontFamily,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
    );
  }
}
