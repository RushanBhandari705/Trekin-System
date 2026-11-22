import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'admin_home_screen.dart';
import 'login_screen.dart';
import 'must_change_password_screen.dart';
import 'officer_home_screen.dart';
import 'splash_screen.dart';
import 'trekker_home_screen.dart';

/// Root gate widget that dynamically routes to the appropriate screen
/// based on the reactive session status and user role
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        switch (authProvider.status) {
          case AuthStatus.unknown:
            return const SplashScreen();

          case AuthStatus.loggedOut:
            return const LoginScreen();

          case AuthStatus.loggedIn:
            // Route to password change prompt if required
            if (authProvider.mustChangePassword) {
              return const MustChangePasswordScreen();
            }

            // Role-based routing for authenticated users
            final role = authProvider.role?.toLowerCase() ?? 'trekker';
            switch (role) {
              case 'admin':
                return const AdminHomeScreen();
              case 'officer':
                return const OfficerHomeScreen();
              case 'trekker':
              default:
                return const TrekkerHomeScreen();
            }
        }
      },
    );
  }
}
