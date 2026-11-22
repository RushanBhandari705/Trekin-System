import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config.dart';
import '../theme/app_theme.dart';
import 'trek_logo.dart';

/// Reusable hero header section featuring misty mountain forest imagery with cream fog fade
class TrekHeroHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badgeText;
  final Widget? statusWidget;
  final double height;

  const TrekHeroHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    this.statusWidget,
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: height),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background misty mountain image
          Positioned.fill(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
              child: Image.asset(
                AppConfig.loginBg,
                fit: BoxFit.cover,
                alignment: const Alignment(0.4, -0.3),
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: AppTheme.warmCream,
                  );
                },
              ),
            ),
          ),

          // Cream Fog Fade Overlay (top to bottom fade for crystal-clear readability)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.45, 0.85, 1.0],
                  colors: [
                    AppTheme.warmCream.withValues(alpha: 0.94),
                    AppTheme.warmCream.withValues(alpha: 0.82),
                    AppTheme.warmCream.withValues(alpha: 0.45),
                    AppTheme.warmCream.withValues(alpha: 0.15),
                  ],
                ),
              ),
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const TrekLogo.appBar(markHeight: 28),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.forestGreen,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.forestGreen.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.darkCharcoal,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.nunito(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.darkCharcoal.withValues(alpha: 0.85),
                  ),
                ),
                if (statusWidget != null) ...[
                  const SizedBox(height: 14),
                  statusWidget!,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
