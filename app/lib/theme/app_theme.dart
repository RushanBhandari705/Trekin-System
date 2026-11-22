import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Central Design Tokens & Theme Configuration for TrekTrail
/// Reused across Login, Register, Home, Dialogs, and all sub-screens
class AppTheme {
  // Brand Colors
  static const Color forestGreen = Color(0xFF2F4A3A); // Primary Deep Forest Green
  static const Color darkCharcoal = Color(0xFF1E2D24); // Headings / Primary text
  static const Color warmCream = Color(0xFFF4F1EA); // Background tint
  static const Color grassGreen = Color(0xFF7BA05B); // Accent fresh grass green
  static const Color mutedGreyGreen = Color(0xFF6B7F72); // Secondary muted text
  static const Color softBorder = Color(0x282F4A3A); // Subtle outline
  static const Color cardFrosted = Color(0xE6FFFFFF); // Frosted translucent white
  static const Color inputFrosted = Color(0xD9FFFFFF); // Frosted input field fill
  static const Color errorRed = Color(0xFFC0392B); // Soft nature red
  static const Color warningAmber = Color(0xFFD97706); // Warning amber

  // Legacy mappings for backwards compatibility
  static const Color darkNavy = forestGreen;
  static const Color primaryBlue = forestGreen;
  static const Color deepBlue = forestGreen;
  static const Color successGreen = grassGreen;
  static const Color checkGreen = grassGreen;
  static const Color accentAmber = grassGreen;
  static const Color subtitleGray = mutedGreyGreen;
  static const Color dividerColor = Color(0x336B7F72);

  // Common Corner Radii
  static const double radiusInput = 18.0;
  static const double radiusCard = 20.0;
  static const double radiusButton = 30.0; // Fully rounded pill
  static const double radiusDialog = 24.0;

  // Box Shadows
  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color(0x0D1E2D24),
      blurRadius: 18,
      spreadRadius: 0,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x122F4A3A),
      blurRadius: 18,
      spreadRadius: 0,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: Color(0x2E2F4A3A),
      blurRadius: 14,
      spreadRadius: 0,
      offset: Offset(0, 6),
    ),
  ];

  // Gradients
  static const LinearGradient fogOverlayGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.35, 0.68, 1.0],
    colors: [
      Color(0xF5F4F1EA), // Misty cream fog top
      Color(0xB3F4F1EA),
      Color(0x33F4F1EA),
      Color(0x00F4F1EA), // Clear forest view bottom
    ],
  );

  static const LinearGradient heroHeaderGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFA2F4A3A),
      Color(0xD92F4A3A),
    ],
  );

  // Typography
  static TextStyle headingLarge({
    Color color = darkCharcoal,
    FontWeight fontWeight = FontWeight.w800,
  }) {
    return GoogleFonts.nunito(
      fontSize: 26,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: -0.3,
    );
  }

  static TextStyle headingMedium({
    Color color = darkCharcoal,
    FontWeight fontWeight = FontWeight.w700,
  }) {
    return GoogleFonts.nunito(
      fontSize: 20,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: -0.2,
    );
  }

  static TextStyle bodyLarge({
    Color color = darkCharcoal,
    FontWeight fontWeight = FontWeight.w600,
  }) {
    return GoogleFonts.nunito(
      fontSize: 16,
      fontWeight: fontWeight,
      color: color,
    );
  }

  static TextStyle bodyMedium({
    Color color = darkCharcoal,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    return GoogleFonts.nunito(
      fontSize: 14.5,
      fontWeight: fontWeight,
      color: color,
    );
  }

  static TextStyle bodySmall({
    Color color = mutedGreyGreen,
    FontWeight fontWeight = FontWeight.normal,
  }) {
    return GoogleFonts.nunito(
      fontSize: 13,
      fontWeight: fontWeight,
      color: color,
    );
  }

  /// System UI overlay style for seamless edge-to-edge transparent bars
  static const SystemUiOverlayStyle lightSystemUiStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  /// Global ThemeData conforming to TrekTrail brand identity
  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: warmCream,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: forestGreen,
        onPrimary: Colors.white,
        secondary: grassGreen,
        onSecondary: Colors.white,
        error: errorRed,
        onError: Colors.white,
        surface: warmCream,
        onSurface: darkCharcoal,
      ),
      textTheme: GoogleFonts.nunitoTextTheme().apply(
        bodyColor: darkCharcoal,
        displayColor: darkCharcoal,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: forestGreen),
        actionsIconTheme: const IconThemeData(color: forestGreen),
        titleTextStyle: GoogleFonts.nunito(
          color: forestGreen,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: warmCream.withValues(alpha: 0.95),
        elevation: 0,
        selectedItemColor: grassGreen,
        unselectedItemColor: forestGreen.withValues(alpha: 0.65),
        selectedLabelStyle: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: GoogleFonts.nunito(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: forestGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: forestGreen.withValues(alpha: 0.2),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: forestGreen,
          side: const BorderSide(color: forestGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusButton),
          ),
          textStyle: GoogleFonts.nunito(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: forestGreen,
          textStyle: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: cardFrosted,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: const BorderSide(color: Color(0x33FFFFFF), width: 1.0),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFrosted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        hintStyle: GoogleFonts.nunito(
          color: mutedGreyGreen.withValues(alpha: 0.75),
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: GoogleFonts.nunito(
          color: forestGreen,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: forestGreen,
        suffixIconColor: forestGreen.withValues(alpha: 0.75),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: Color(0x262F4A3A), width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: Color(0x1F2F4A3A), width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: forestGreen, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: errorRed, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusInput),
          borderSide: const BorderSide(color: errorRed, width: 1.6),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: warmCream,
        elevation: 12,
        shadowColor: forestGreen.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusDialog),
        ),
        titleTextStyle: GoogleFonts.nunito(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: darkCharcoal,
        ),
        contentTextStyle: GoogleFonts.nunito(
          fontSize: 14.5,
          color: darkCharcoal,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: forestGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        contentTextStyle: GoogleFonts.nunito(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x266B7F72),
        thickness: 1,
        space: 24,
      ),
    );
  }
}
