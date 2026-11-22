import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/validators.dart';

/// Modal dialog allowing authenticated users to change their password from any home screen
Future<void> showChangePasswordDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (BuildContext dialogContext) {
      return const _ChangePasswordDialogContent();
    },
  );
}

class _ChangePasswordDialogContent extends StatefulWidget {
  const _ChangePasswordDialogContent();

  @override
  State<_ChangePasswordDialogContent> createState() => _ChangePasswordDialogContentState();
}

class _ChangePasswordDialogContentState extends State<_ChangePasswordDialogContent> {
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

  Future<void> _submitChange() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    authProvider.clearErrors();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await authProvider.changePassword(
      oldPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
      confirmNewPassword: _confirmPasswordController.text,
    );

    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password updated successfully!'),
          backgroundColor: AppTheme.grassGreen,
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    required bool isPassword,
    required bool isVisible,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword && !isVisible,
        validator: validator,
        style: GoogleFonts.nunito(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: AppTheme.darkCharcoal,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.nunito(
            fontSize: 14,
            color: AppTheme.mutedGreyGreen.withValues(alpha: 0.75),
          ),
          prefixIcon: Icon(prefixIcon, color: AppTheme.forestGreen, size: 20),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    isVisible ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    color: AppTheme.mutedGreyGreen,
                    size: 18,
                  ),
                  onPressed: onToggle,
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: InputBorder.none,
          filled: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return AlertDialog(
      backgroundColor: AppTheme.warmCream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.grassGreen.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.password, color: AppTheme.forestGreen, size: 20),
          ),
          const SizedBox(width: 10),
          Text(
            'Change Password',
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: AppTheme.darkCharcoal,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: double.maxFinite,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (authProvider.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.errorRed.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      authProvider.errorMessage!,
                      style: GoogleFonts.nunito(color: AppTheme.errorRed, fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _buildField(
                  controller: _currentPasswordController,
                  hintText: 'Current Password',
                  prefixIcon: Icons.lock_clock_outlined,
                  isPassword: true,
                  isVisible: _isCurrentPasswordVisible,
                  onToggle: () => setState(() => _isCurrentPasswordVisible = !_isCurrentPasswordVisible),
                  validator: (val) => val == null || val.isEmpty ? 'Current password is required' : null,
                ),
                const SizedBox(height: 10),
                _buildField(
                  controller: _newPasswordController,
                  hintText: 'New Password (min. 8 chars)',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  isVisible: _isNewPasswordVisible,
                  onToggle: () => setState(() => _isNewPasswordVisible = !_isNewPasswordVisible),
                  validator: Validators.validatePassword,
                ),
                const SizedBox(height: 10),
                _buildField(
                  controller: _confirmPasswordController,
                  hintText: 'Confirm New Password',
                  prefixIcon: Icons.lock_reset,
                  isPassword: true,
                  isVisible: _isConfirmPasswordVisible,
                  onToggle: () => setState(() => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                  validator: (val) => Validators.validateConfirmPassword(val, _newPasswordController.text),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: GoogleFonts.nunito(color: AppTheme.mutedGreyGreen, fontWeight: FontWeight.w700),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.forestGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          ),
          onPressed: authProvider.isLoading ? null : _submitChange,
          child: authProvider.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text('Update', style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
