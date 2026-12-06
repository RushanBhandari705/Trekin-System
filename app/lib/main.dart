import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'config.dart';
import 'providers/auth_provider.dart';
import 'providers/trek_provider.dart';
import 'screens/auth_gate.dart';
import 'theme/app_theme.dart';

void main() async {
  // Ensure Flutter engine bindings are initialized before accessing secure storage
  WidgetsFlutterBinding.ensureInitialized();

  // Configure true edge-to-edge transparent system bars
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(AppTheme.lightSystemUiStyle);

  final authProvider = AuthProvider();
  final trekProvider = TrekProvider();

  // Evaluate encrypted session and offline token state on startup
  authProvider.loadSavedSession();
  trekProvider.loadOfflineCache();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<TrekProvider>.value(value: trekProvider),
      ],
      child: const TrekCheckApp(),
    ),
  );
}

/// Root Application Widget for Trek Check
class TrekCheckApp extends StatelessWidget {
  const TrekCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.themeData,
      home: const AuthGate(),
    );
  }
}
