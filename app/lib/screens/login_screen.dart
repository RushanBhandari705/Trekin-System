import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dev_demo_credentials.dart';
import '../utils/validators.dart';
import '../widgets/role_selector.dart';
import '../widgets/trek_logo.dart';
import '../widgets/trek_text_field.dart';
import 'register_screen.dart';

/// Trek Check Login Screen with progressive blur over the background photo,
/// centered brand lockup, role selector, 56px input fields, and 8px grid spacing.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _selectedRole = 'trekker';
  bool _isPasswordVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(AppConfig.loginBg), context);
    precacheImage(const AssetImage(AppConfig.logoMark), context);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _getRoleDisplayName(String role) {
    switch (role.toLowerCase()) {
      case 'officer':
        return 'Checkpoint Officer';
      case 'admin':
        return 'System Admin';
      case 'trekker':
      default:
        return 'Trekker';
    }
  }

  Future<void> _handleLogin() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    authProvider.clearErrors();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await authProvider.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (success) {
      final actualRole = authProvider.role?.toLowerCase() ?? '';
      if (actualRole != _selectedRole.toLowerCase()) {
        setState(() {
          _selectedRole = actualRole;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Signed in as ${_getRoleDisplayName(actualRole)}.',
              ),
              backgroundColor: AppTheme.forestGreen,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          );
        }
      }
    } else if (mounted) {
      final error = authProvider.errorMessage ?? 'Unable to sign in. Please verify your credentials.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: AppTheme.errorRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      );
    }
  }

  void _handleForgotPassword() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Password reset will be available in the next sprint.',
          style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
        backgroundColor: AppTheme.forestGreen,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  void _showDevCredentialSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.warmCream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Demo Auto-Fill',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.forestGreen,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.terrain, color: AppTheme.forestGreen),
                  title: const Text('Trekker Account'),
                  subtitle: Text(DevDemoCredentials.trekkerEmail),
                  onTap: () {
                    final (email, pass) = DevDemoCredentials.getCredentialsForRole('trekker');
                    setState(() {
                      _selectedRole = 'trekker';
                      _emailController.text = email;
                      _passwordController.text = pass;
                    });
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.shield_outlined, color: AppTheme.forestGreen),
                  title: const Text('Checkpoint Officer'),
                  subtitle: Text(DevDemoCredentials.officerEmail),
                  onTap: () {
                    final (email, pass) = DevDemoCredentials.getCredentialsForRole('officer');
                    setState(() {
                      _selectedRole = 'officer';
                      _emailController.text = email;
                      _passwordController.text = pass;
                    });
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined, color: AppTheme.forestGreen),
                  title: const Text('System Admin'),
                  subtitle: Text(DevDemoCredentials.adminEmail),
                  onTap: () {
                    final (email, pass) = DevDemoCredentials.getCredentialsForRole('admin');
                    setState(() {
                      _selectedRole = 'admin';
                      _emailController.text = email;
                      _passwordController.text = pass;
                    });
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppTheme.warmCream,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Full-screen mountain background photo: sharp base layer
            Positioned.fill(
              child: Image.asset(
                AppConfig.loginBg,
                fit: BoxFit.cover,
                alignment: const Alignment(0.65, 0.0),
              ),
            ),

            // 2. Progressive blur layer: top ~40% stays sharp, blur smoothly fades in from ~40% to full strength (~14 sigma) at ~65%
            Positioned.fill(
              child: IgnorePointer(
                child: ShaderMask(
                  shaderCallback: (bounds) {
                    return const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.40, 0.65, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black,
                        Colors.black,
                      ],
                    ).createShader(bounds);
                  },
                  blendMode: BlendMode.dstIn,
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Image.asset(
                      AppConfig.loginBg,
                      fit: BoxFit.cover,
                      alignment: const Alignment(0.65, 0.0),
                    ),
                  ),
                ),
              ),
            ),

            // 3. White-to-transparent gradient (about 25-35% opacity) over the blurred area for calm readability
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.38, 0.52, 0.72, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        Color(0x38FFFFFF), // ~22% white
                        Color(0x5EFFFFFF), // ~37% white
                        Color(0x6EFFFFFF), // ~43% white
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 4. Foreground Content: Scrollable, keyboard-aware, padded 24px horizontally
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),

                        // TOP SHARP AREA: Center-aligned logo, app name "Trek Check", and tagline
                        // Moved up slightly so the sharp mountain photo & hiker remain clearly visible above the form
                        GestureDetector(
                          onLongPress: _showDevCredentialSheet,
                          child: const TrekLogo(
                            markHeight: 62,
                            showWordmark: true,
                            showTagline: true,
                            title: 'Trek Check',
                            tagline: 'Check in. Stay safe. Trek on.',
                            color: AppTheme.forestGreen,
                            crossAxisAlignment: CrossAxisAlignment.center,
                          ),
                        ),

                        // 24px spacing into the blurred zone
                        const SizedBox(height: 24),

                        // BLURRED ZONE: Role Selector (Trekker, Officer, Admin)
                        RoleSelector(
                          selectedRole: _selectedRole,
                          onRoleChanged: (role) {
                            setState(() {
                              _selectedRole = role;
                            });
                          },
                        ),

                        // 16px vertical gap
                        const SizedBox(height: 16),

                        // Email Address Input (56px height, 16px radius, 16px inner padding)
                        TrekTextField(
                          controller: _emailController,
                          hintText: 'Email Address',
                          prefixIcon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: Validators.validateEmail,
                        ),

                        // 16px vertical gap
                        const SizedBox(height: 16),

                        // Password Input (56px height, 16px radius, centered eye toggle)
                        TrekTextField(
                          controller: _passwordController,
                          hintText: 'Password',
                          prefixIcon: Icons.lock_outline_rounded,
                          isPassword: true,
                          isPasswordVisible: _isPasswordVisible,
                          onToggleVisibility: () {
                            setState(() {
                              _isPasswordVisible = !_isPasswordVisible;
                            });
                          },
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _handleLogin(),
                          validator: (val) {
                            if (val == null || val.isEmpty) {
                              return 'Password is required';
                            }
                            if (val.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                        ),

                        // 8px spacing directly under password field
                        const SizedBox(height: 8),

                        // Right-aligned "Forgot password?" link (bold dark green #1F3D2E, high contrast, no overlap)
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _handleForgotPassword,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                'Forgot password?',
                                style: GoogleFonts.nunito(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF1F3D2E),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // 16px spacing before Login button
                        const SizedBox(height: 16),

                        // Login Button (56px height, full width, bold label, loading spinner)
                        SizedBox(
                          height: 56,
                          child: ElevatedButton(
                            onPressed: authProvider.isLoading ? null : _handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.forestGreen,
                              foregroundColor: Colors.white,
                              elevation: 2,
                              shadowColor: AppTheme.forestGreen.withValues(alpha: 0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: authProvider.isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  )
                                : Text(
                                    'Login',
                                    style: GoogleFonts.nunito(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                          ),
                        ),

                        // 24px spacing below Login button
                        const SizedBox(height: 24),

                        // Centered "Don't have an account? Register" link (whole row tappable, >= 48px height)
                        Center(
                          child: SizedBox(
                            height: 48,
                            child: InkWell(
                              onTap: () {
                                authProvider.clearErrors();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (context) => const RegisterScreen(),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Center(
                                  child: Text.rich(
                                    TextSpan(
                                      style: GoogleFonts.nunito(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF1E2822),
                                      ),
                                      children: const [
                                        TextSpan(text: "Don't have an account? "),
                                        TextSpan(
                                          text: 'Register',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.forestGreen,
                                            decoration: TextDecoration.underline,
                                            decorationColor: AppTheme.forestGreen,
                                            decorationThickness: 1.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
