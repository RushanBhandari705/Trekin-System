import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config.dart';
import '../theme/app_theme.dart';

/// Reusable Trek Check Logo Widget supporting mark, full lockup, and appbar formats
class TrekLogo extends StatelessWidget {
  final double markHeight;
  final bool showWordmark;
  final bool showTagline;
  final bool isHorizontal;
  final Color? color;
  final CrossAxisAlignment crossAxisAlignment;
  final String title;
  final String tagline;

  const TrekLogo({
    super.key,
    this.markHeight = 56,
    this.showWordmark = true,
    this.showTagline = true,
    this.isHorizontal = false,
    this.color,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.title = AppConfig.appName,
    this.tagline = AppConfig.appTagline,
  });

  /// Horizontal variant for AppBars: [Mountain+Hiker Mark] Trek Check
  const TrekLogo.appBar({
    super.key,
    this.markHeight = 28,
    this.showWordmark = true,
    this.showTagline = false,
    this.isHorizontal = true,
    this.color = AppTheme.forestGreen,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.title = AppConfig.appName,
    this.tagline = AppConfig.appTagline,
  });

  /// Compact Mark only
  const TrekLogo.mark({
    super.key,
    this.markHeight = 48,
    this.showWordmark = false,
    this.showTagline = false,
    this.isHorizontal = false,
    this.color,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.title = AppConfig.appName,
    this.tagline = AppConfig.appTagline,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? AppTheme.forestGreen;

    // Mountain + Hiker Mark SVG
    final markWidget = SvgPicture.asset(
      'assets/images/logo_mark.svg',
      height: markHeight,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
      placeholderBuilder: (context) => Image.asset(
        'assets/images/logo_mark.png',
        height: markHeight,
        fit: BoxFit.contain,
      ),
    );

    if (!showWordmark && !showTagline) {
      return markWidget;
    }

    if (isHorizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          markWidget,
          const SizedBox(width: 10),
          Text(
            title,
            style: GoogleFonts.nunito(
              fontSize: markHeight * 0.72,
              fontWeight: FontWeight.w800,
              color: effectiveColor,
              letterSpacing: -0.4,
            ),
          ),
        ],
      );
    }

    // Vertical Lockup
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        markWidget,
        if (showWordmark) ...[
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.nunito(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              color: effectiveColor,
              letterSpacing: -0.4,
              height: 1.1,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        if (showTagline) ...[
          const SizedBox(height: 4),
          Text(
            tagline,
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: effectiveColor.withValues(alpha: 0.90),
              letterSpacing: 0.2,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
