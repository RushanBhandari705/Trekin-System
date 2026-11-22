import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

/// Legacy AuthTheme bridge pointing directly to the central AppTheme tokens
class AuthTheme {
  // Brand colors
  static const Color cyan = AppTheme.grassGreen;
  static const Color cyanDeeper = AppTheme.forestGreen;
  static const Color cyanGlow = AppTheme.grassGreen;
  static const Color darkNavy = AppTheme.forestGreen;
  static const Color softRed = AppTheme.errorRed;
  static const Color glassPanelBg = Color(0xD9FFFFFF);
  static const Color glassPanelBorder = Color(0x332F4A3A);
  static const Color pillTranslucentBg = Color(0xF2FFFFFF);
  static const Color pillOutline = Color(0x332F4A3A);
  static const Color errorBannerBg = Color(0xE62F4A3A);

  // Text Styles
  static TextStyle titleStyle = GoogleFonts.nunito(
    fontSize: 26,
    fontWeight: FontWeight.w900,
    color: AppTheme.darkCharcoal,
    letterSpacing: -0.3,
  );

  static TextStyle subtitleStyle = GoogleFonts.nunito(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppTheme.mutedGreyGreen,
  );

  static TextStyle fieldLabelStyle = GoogleFonts.nunito(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppTheme.forestGreen,
  );

  static TextStyle roleTabSelectedStyle = GoogleFonts.nunito(
    fontSize: 12,
    fontWeight: FontWeight.w800,
    color: AppTheme.forestGreen,
  );

  static TextStyle roleTabUnselectedStyle = GoogleFonts.nunito(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppTheme.mutedGreyGreen,
  );

  static TextStyle inputTextStyle = GoogleFonts.nunito(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppTheme.darkCharcoal,
  );

  static TextStyle inputHintStyle = GoogleFonts.nunito(
    fontSize: 14.5,
    fontWeight: FontWeight.w500,
    color: AppTheme.mutedGreyGreen.withValues(alpha: 0.75),
  );

  static TextStyle errorTextStyle = GoogleFonts.nunito(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppTheme.errorRed,
  );

  static TextStyle linkStyle = GoogleFonts.nunito(
    fontSize: 13,
    fontWeight: FontWeight.w800,
    color: AppTheme.forestGreen,
  );

  static TextStyle footerStyle = GoogleFonts.nunito(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppTheme.mutedGreyGreen,
  );

  static const LinearGradient overlayGradient = AppTheme.fogOverlayGradient;
}
