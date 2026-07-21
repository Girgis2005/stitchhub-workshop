import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // These are defaults, overridden by ThemeService
  static Color primary = const Color(0xFF5b5fe3);
  static Color primaryDark = const Color(0xFF4a4ed1);
  static const Color success = Color(0xFF10b981);
  static const Color danger = Color(0xFFef4444);
  static const Color warning = Color(0xFFf59e0b);
  static Color textDark = const Color(0xFF0f172a);
  static Color textLight = const Color(0xFF475569);
  static const Color background = Color(0xFFF8FAFC);
  static const Color cardBg = Colors.white;

  // Dark mode variants
  static const Color textDarkDM = Color(0xFFf1f5f9);
  static const Color textLightDM = Color(0xFF94a3b8);

  /// Get the right textLight color based on brightness
  static Color getTextLight(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? textLightDM : textLight;
  }

  /// Get the right textDark color based on brightness
  static Color getTextDark(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? textDarkDM : textDark;
  }

  static TextTheme _buildTextTheme(bool isArabic, Brightness brightness) {
    final baseTheme = brightness == Brightness.light
        ? ThemeData.light().textTheme
        : ThemeData.dark().textTheme;
    return isArabic
        ? GoogleFonts.cairoTextTheme(baseTheme)
        : GoogleFonts.poppinsTextTheme(baseTheme);
  }

  static ThemeData lightTheme({bool isArabic = true, Color? color, Color? colorDark}) {
    final p = color ?? primary;
    final textTheme = _buildTextTheme(isArabic, Brightness.light);
    return ThemeData(
      useMaterial3: true,
      textTheme: textTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: p,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: (isArabic
                ? GoogleFonts.cairo(fontWeight: FontWeight.w600)
                : GoogleFonts.poppins(fontWeight: FontWeight.w600))
            .copyWith(fontSize: 18, color: Colors.white),
      ),
      cardTheme: CardTheme(
        color: cardBg,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(
          fontFamily: isArabic ? 'Cairo' : 'Poppins',
          fontSize: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: (isArabic
                  ? GoogleFonts.cairo(fontWeight: FontWeight.w600)
                  : GoogleFonts.poppins(fontWeight: FontWeight.w600))
              .copyWith(fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p,
        foregroundColor: Colors.white,
      ),
    );
  }

  static ThemeData darkTheme({bool isArabic = true, Color? color, Color? colorDark}) {
    final p = color ?? primary;
    final textTheme = _buildTextTheme(isArabic, Brightness.dark).apply(
      bodyColor: Colors.white,
      displayColor: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      textTheme: textTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p,
        brightness: Brightness.dark,
      ).copyWith(
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFF0f172a),
      appBarTheme: AppBarTheme(
        backgroundColor: const Color(0xFF1e293b),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: (isArabic
                ? GoogleFonts.cairo(fontWeight: FontWeight.w600)
                : GoogleFonts.poppins(fontWeight: FontWeight.w600))
            .copyWith(fontSize: 18, color: Colors.white),
      ),
      cardTheme: CardTheme(
        color: const Color(0xFF1e293b),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1e293b),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF334155)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: (isArabic
                  ? GoogleFonts.cairo(fontWeight: FontWeight.w600)
                  : GoogleFonts.poppins(fontWeight: FontWeight.w600))
              .copyWith(fontSize: 15),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p,
        foregroundColor: Colors.white,
      ),
    );
  }
}
