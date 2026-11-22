import 'package:flutter/material.dart';

/// Application configuration and environment constants for Trek Check
class AppConfig {
  /// App Brand Name & Tagline
  static const String appName = 'Trek Check';
  static const String appTagline = 'Check in. Stay safe. Trek on.';

  /// Base URL for backend API.
  /// 
  /// Note for development:
  /// - Android Emulator: 'http://10.0.2.2:3000' (10.0.2.2 maps to host Mac localhost)
  /// - Physical Android Phone: Use your Mac's LAN IP address on the same Wi-Fi.
  ///   Find your IP on macOS terminal with: `ipconfig getifaddr en0`
  ///   For example: 'http://192.168.1.150:3000'
  static const String baseUrl = 'http://10.0.2.2:3000';

  /// Trek Check Brand Color Palette
  static const Color darkNavy = Color(0xFF2F4A3A); // Deep Forest Green Primary
  static const Color mountainBlue = Color(0xFF2F4A3A); // Forest Green Primary
  static const Color checkGreen = Color(0xFF7BA05B); // Grass Green Accent
  static const Color backgroundColor = Color(0xFFF4F1EA); // Warm Cream Background
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color textMuted = Color(0xFF6B7F72); // Muted Grey-Green
  static const Color errorRed = Color(0xFFC0392B);
  static const Color warningOrange = Color(0xFFD97706);

  /// Asset Image Paths
  static const String logoMark = 'assets/images/logo_mark.png';
  static const String logoFull = 'assets/images/logo_full.png';
  static const String logoLight = 'assets/images/logo_light.png';
  static const String appIcon = 'assets/images/app_icon.png';
  static const String loginBg = 'assets/images/login_bg.jpg';
}
