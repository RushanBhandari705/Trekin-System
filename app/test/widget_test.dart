import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:app/providers/auth_provider.dart';
import 'package:app/screens/splash_screen.dart';
import 'package:app/screens/login_screen.dart';
import 'package:app/screens/register_screen.dart';
import 'package:app/screens/trekker_home_screen.dart';
import 'package:app/screens/officer_home_screen.dart';
import 'package:app/screens/admin_home_screen.dart';
import 'package:app/screens/must_change_password_screen.dart';
import 'package:app/theme/app_theme.dart';

void main() {
  testWidgets('App renders SplashScreen with Trek Check branding', (WidgetTester tester) async {
    final authProvider = AuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const SplashScreen(),
        ),
      ),
    );

    expect(find.text('Trek Check'), findsOneWidget);
    expect(find.text('Check in. Stay safe. Trek on.'), findsOneWidget);
    expect(find.text('Checking offline session...'), findsOneWidget);
  });

  testWidgets('LoginScreen displays Trek Check branding, role selector, and 56px inputs', (WidgetTester tester) async {
    final authProvider = AuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const LoginScreen(),
        ),
      ),
    );

    // App name & tagline
    expect(find.text('Trek Check'), findsOneWidget);
    expect(find.text('Check in. Stay safe. Trek on.'), findsOneWidget);

    // 3-role selector
    expect(find.text('Trekker'), findsOneWidget);
    expect(find.text('Officer'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);

    // Inputs
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    // Action button & Register link
    expect(find.text('Login'), findsOneWidget);
    expect(find.textContaining('Register'), findsOneWidget);

    // Social buttons & divider must NOT exist
    expect(find.text('or continue with'), findsNothing);
    expect(find.byIcon(Icons.apple), findsNothing);
  });

  testWidgets('RegisterScreen displays Create Account header and form fields with role selector', (WidgetTester tester) async {
    final authProvider = AuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const RegisterScreen(),
        ),
      ),
    );

    expect(find.text('Create Account'), findsNWidgets(2));
    expect(find.text('Trekker'), findsOneWidget);
    expect(find.text('Officer'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);

    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('Password (min. 6 characters)'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.text('Create Account'), findsNWidgets(2));
    expect(find.textContaining('Login'), findsOneWidget);
  });

  testWidgets('TrekkerHomeScreen renders with Trek Check theme, hero header, and nav bar', (WidgetTester tester) async {
    final authProvider = AuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const TrekkerHomeScreen(),
        ),
      ),
    );

    expect(find.text('Trekker Portal'), findsOneWidget);
    expect(find.textContaining('Namaste'), findsOneWidget);
    expect(find.text('Trekker Features'), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Routes'), findsOneWidget);
  });

  testWidgets('OfficerHomeScreen renders with officer operations and nav bar', (WidgetTester tester) async {
    final authProvider = AuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const OfficerHomeScreen(),
        ),
      ),
    );

    expect(find.text('Officer Portal'), findsOneWidget);
    expect(find.text('Officer Operations'), findsOneWidget);
    expect(find.text('Checkpoint Log'), findsOneWidget);
    expect(find.text('Sync'), findsNWidgets(2));
  });

  testWidgets('AdminHomeScreen renders with admin modules and nav bar', (WidgetTester tester) async {
    final authProvider = AuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const AdminHomeScreen(),
        ),
      ),
    );

    expect(find.text('Admin Portal'), findsOneWidget);
    expect(find.text('Management Modules'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Users'), findsNWidgets(2));
  });

  testWidgets('MustChangePasswordScreen renders with password change form', (WidgetTester tester) async {
    final authProvider = AuthProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.themeData,
          home: const MustChangePasswordScreen(),
        ),
      ),
    );

    expect(find.text('Password Update Required'), findsOneWidget);
    expect(find.text('Update Password'), findsOneWidget);
  });
}
