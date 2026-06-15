import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Lista de colores disponibles para la app
  static final List<ThemeColor> themeColors = [
    ThemeColor(name: 'Teal Cyan', color: const Color(0xFF009688)),
    ThemeColor(name: 'Ocean Blue', color: const Color(0xFF2196F3)),
    ThemeColor(name: 'Sunset Coral', color: const Color(0xFFFF7043)),
    ThemeColor(name: 'Forest Green', color: const Color(0xFF4CAF50)),
    ThemeColor(name: 'Lavender', color: const Color(0xFF7E57C2)),
    ThemeColor(name: 'Sunrise Orange', color: const Color(0xFFFF9800)),
    ThemeColor(name: 'Rose Pink', color: const Color(0xFFEC407A)),
    ThemeColor(name: 'Slate Gray', color: const Color(0xFF607D8B)),
  ];

  // Lista de fuentes disponibles (usando Google Fonts)
  static final List<AppFont> appFonts = [
    AppFont(name: 'Roboto', getTextStyle: () => GoogleFonts.roboto()),
    AppFont(name: 'Montserrat', getTextStyle: () => GoogleFonts.montserrat()),
    AppFont(name: 'Open Sans', getTextStyle: () => GoogleFonts.openSans()),
    AppFont(name: 'Poppins', getTextStyle: () => GoogleFonts.poppins()),
    AppFont(name: 'Lato', getTextStyle: () => GoogleFonts.lato()),
  ];

  // Obtener índice del color actual (por defecto Teal Cyan)
  static int getDefaultColorIndex() {
    return 0;
  }

  // Obtener índice de fuente por defecto (Roboto)
  static int getDefaultFontIndex() {
    return 0;
  }

  // Generar ThemeData con el color y fuente seleccionados
  static ThemeData getTheme(Color color, int fontIndex) {
    final font = appFonts[fontIndex];
    final textStyle = font.getTextStyle();

    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: color,
        brightness: Brightness.light,
      ),
      // Aplicar fuente mediante textTheme
      textTheme: TextTheme(
        displayLarge: textStyle,
        displayMedium: textStyle,
        displaySmall: textStyle,
        headlineLarge: textStyle,
        headlineMedium: textStyle,
        headlineSmall: textStyle,
        titleLarge: textStyle,
        titleMedium: textStyle,
        titleSmall: textStyle,
        bodyLarge: textStyle,
        bodyMedium: textStyle,
        bodySmall: textStyle,
        labelLarge: textStyle,
        labelMedium: textStyle,
        labelSmall: textStyle,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        titleTextStyle: textStyle.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: textStyle,
        labelStyle: textStyle,
      ),
    );
  }
}

class ThemeColor {
  final String name;
  final Color color;

  ThemeColor({required this.name, required this.color});
}

class AppFont {
  final String name;
  final TextStyle Function() getTextStyle;

  AppFont({required this.name, required this.getTextStyle});
}
