import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_theme.dart';
import '../widgets/auth_background.dart';
import '../widgets/trek_logo.dart';

/// Initial splash screen shown while reading and verifying the local encrypted session
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthBackground(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // TrekTrail Mountain & Hiker Logo with Wordmark & Tagline
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppTheme.softShadow,
              ),
              child: const TrekLogo(
                markHeight: 64,
                showWordmark: true,
                showTagline: true,
                color: AppTheme.forestGreen,
                crossAxisAlignment: CrossAxisAlignment.center,
              ),
            ),
            const SizedBox(height: 40),

            // Loading Spinner in Grass Green Accent
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.8,
                valueColor: AlwaysStoppedAnimation<Color>(AppTheme.grassGreen),
              ),
            ),
            const SizedBox(height: 16),

            // Status message
            Text(
              'Checking offline session...',
              style: GoogleFonts.nunito(
                color: AppTheme.darkCharcoal,
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
