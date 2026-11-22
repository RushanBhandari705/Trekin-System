import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config.dart';
import '../theme/app_theme.dart';

/// Full-screen fixed mountain background with a misty cream fog overlay at top.
/// Extends edge-to-edge behind transparent status bar and navigation bar.
class AuthBackground extends StatelessWidget {
  final Widget child;

  const AuthBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light, // iOS: dark text in status bar
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.warmCream,
        extendBody: true,
        extendBodyBehindAppBar: true,
        resizeToAvoidBottomInset: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Full-screen mountain & forest background photo
            Positioned.fill(
              child: Image.asset(
                AppConfig.loginBg,
                fit: BoxFit.cover,
                alignment: const Alignment(0.7, 0.0), // Keeps hiker on the right cliff clearly visible
                errorBuilder: (context, error, stackTrace) {
                  return const _MistyMountainFallback();
                },
              ),
            ),

            // 2. Soft cream fog overlay at the top fading to clear vivid green bottom
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.28, 0.60, 1.0],
                    colors: [
                      Color(0xEBF4F1EA), // Washed out cream fog at top
                      Color(0x99F4F1EA), // Soft mist in mid-ground
                      Color(0x22F4F1EA), // Faint mist
                      Color(0x00F4F1EA), // Completely transparent at bottom for rich vivid green pines
                    ],
                  ),
                ),
              ),
            ),

            // 3. Foreground content
            SafeArea(
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// Fallback painter if background image asset is loading
class _MistyMountainFallback extends StatelessWidget {
  const _MistyMountainFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF4F1EA),
            Color(0xFFDCE5DD),
            Color(0xFF2F4A3A),
          ],
        ),
      ),
    );
  }
}
