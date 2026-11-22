import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/auth_background.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/trek_logo.dart';

/// Screen displayed when user account flag `must_change_password` is true.
/// Allows the user to set a secure permanent password and automatically
/// unlocks access to their role-based home portal upon success.
class MustChangePasswordScreen extends StatefulWidget {
  const MustChangePasswordScreen({super.key});

  @override
  State<MustChangePasswordScreen> createState() => _MustChangePasswordScreenState();
}

class _MustChangePasswordScreenState extends State<MustChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isCurrentPasswordVisible = false;
  bool _isNewPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    authProvider.clearErrors();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await authProvider.changePassword(
      oldPassword: _currentPasswordController.text.trim().isNotEmpty
          ? _currentPasswordController.text
          : null,
      newPassword: _newPasswordController.text,
      confirmNewPassword: _confirmPasswordController.text,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated successfully! Welcome to TrekTrail.'),
          backgroundColor: AppTheme.grassGreen,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildFieldContainer({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final double formWidth = (screenWidth * 0.85).clamp(300.0, 440.0);

    return AuthBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const TrekLogo.appBar(markHeight: 26),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: AppTheme.forestGreen),
              tooltip: 'Log Out',
              onPressed: () => showLogoutConfirmationDialog(context),
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: SizedBox(
              width: formWidth,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Password Update Required',
                      style: GoogleFonts.nunito(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.darkCharcoal,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Please set a secure permanent password to access your TrekTrail portal.',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: AppTheme.mutedGreyGreen,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Current Password
                    _buildFieldContainer(
                      child: TextFormField(
                        controller: _currentPasswordController,
                        obscureText: !_isCurrentPasswordVisible,
                        textInputAction: TextInputAction.next,
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkCharcoal,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Temporary Password (if applicable)',
                          hintStyle: GoogleFonts.nunito(
                            color: const Color(0xFF6B7F72).withValues(alpha: 0.70),
                            fontSize: 14.5,
                          ),
                          prefixIcon: const Icon(Icons.lock_clock_outlined, color: AppTheme.forestGreen, size: 21),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isCurrentPasswordVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppTheme.mutedGreyGreen,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                _isCurrentPasswordVisible = !_isCurrentPasswordVisible;
                              });
                            },
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                          border: InputBorder.none,
                          filled: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // New Password
                    _buildFieldContainer(
                      child: TextFormField(
                        controller: _newPasswordController,
                        obscureText: !_isNewPasswordVisible,
                        textInputAction: TextInputAction.next,
                        validator: Validators.validatePassword,
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkCharcoal,
                        ),
                        decoration: InputDecoration(
                          hintText: 'New Password (min. 8 characters)',
                          hintStyle: GoogleFonts.nunito(
                            color: const Color(0xFF6B7F72).withValues(alpha: 0.70),
                            fontSize: 14.5,
                          ),
                          prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppTheme.forestGreen, size: 21),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isNewPasswordVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppTheme.mutedGreyGreen,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                _isNewPasswordVisible = !_isNewPasswordVisible;
                              });
                            },
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                          border: InputBorder.none,
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(color: AppTheme.errorRed, width: 1.2),
                          ),
                          filled: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Confirm New Password
                    _buildFieldContainer(
                      child: TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: !_isConfirmPasswordVisible,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _handleSubmit(),
                        validator: (val) => Validators.validateConfirmPassword(val, _newPasswordController.text),
                        style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.darkCharcoal,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Confirm New Password',
                          hintStyle: GoogleFonts.nunito(
                            color: const Color(0xFF6B7F72).withValues(alpha: 0.70),
                            fontSize: 14.5,
                          ),
                          prefixIcon: const Icon(Icons.lock_reset_rounded, color: AppTheme.forestGreen, size: 21),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _isConfirmPasswordVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppTheme.mutedGreyGreen,
                              size: 20,
                            ),
                            onPressed: () {
                              setState(() {
                                _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                              });
                            },
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                          border: InputBorder.none,
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(color: AppTheme.errorRed, width: 1.2),
                          ),
                          filled: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: authProvider.isLoading ? null : _handleSubmit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.forestGreen,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          shadowColor: AppTheme.forestGreen.withValues(alpha: 0.35),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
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
                                'Update Password',
                                style: GoogleFonts.nunito(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
