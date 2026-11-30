import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dev_demo_credentials.dart';

/// Shows an interactive role switching dialog allowing testers and evaluators
/// to switch between Trekker, Checkpoint Officer, and Admin in 1 tap.
Future<void> showSwitchRoleDialog(BuildContext context) async {
  final authProvider = Provider.of<AuthProvider>(context, listen: false);
  final currentRole = authProvider.role?.toLowerCase() ?? 'trekker';

  await showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (modalContext) {
      return Container(
        decoration: BoxDecoration(
          color: AppTheme.warmCream,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: AppTheme.cardShadow,
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.mutedGreyGreen.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.grassGreen.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.swap_horiz, color: AppTheme.forestGreen, size: 22),
                ),
                const SizedBox(width: 10),
                Text(
                  'Switch User Role',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkCharcoal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Select a role to preview its dedicated portal and permissions:',
              style: GoogleFonts.nunito(
                fontSize: 13.5,
                color: AppTheme.mutedGreyGreen,
              ),
            ),
            const SizedBox(height: 18),

            // Option 1: Trekker
            _buildRoleOption(
              context: modalContext,
              title: 'Trekker Portal',
              subtitle: 'Plan routes & offline trek code',
              icon: Icons.terrain,
              iconColor: AppTheme.forestGreen,
              isSelected: currentRole == 'trekker',
              onTap: () async {
                Navigator.of(modalContext).pop();
                if (currentRole != 'trekker') {
                  final (email, pass) = DevDemoCredentials.getCredentialsForRole('trekker');
                  await authProvider.login(
                    email: email,
                    password: pass,
                  );
                }
              },
            ),
            const SizedBox(height: 10),

            // Option 2: Checkpoint Officer
            _buildRoleOption(
              context: modalContext,
              title: 'Checkpoint Officer Portal',
              subtitle: 'Field checkpoint operations & sync',
              icon: Icons.shield_outlined,
              iconColor: AppTheme.forestGreen,
              isSelected: currentRole == 'officer',
              onTap: () async {
                Navigator.of(modalContext).pop();
                if (currentRole != 'officer') {
                  final (email, pass) = DevDemoCredentials.getCredentialsForRole('officer');
                  await authProvider.login(
                    email: email,
                    password: pass,
                  );
                }
              },
            ),
            const SizedBox(height: 10),

            // Option 3: Administrator
            _buildRoleOption(
              context: modalContext,
              title: 'Administrator Portal',
              subtitle: 'System governance & route directory',
              icon: Icons.admin_panel_settings_outlined,
              iconColor: AppTheme.forestGreen,
              isSelected: currentRole == 'admin',
              onTap: () async {
                Navigator.of(modalContext).pop();
                if (currentRole != 'admin') {
                  final (email, pass) = DevDemoCredentials.getCredentialsForRole('admin');
                  await authProvider.login(
                    email: email,
                    password: pass,
                  );
                }
              },
            ),
          ],
        ),
      );
    },
  );
}

Widget _buildRoleOption({
  required BuildContext context,
  required String title,
  required String subtitle,
  required IconData icon,
  required Color iconColor,
  required bool isSelected,
  required VoidCallback onTap,
}) {
  return Material(
    color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.6),
    borderRadius: BorderRadius.circular(16),
    elevation: isSelected ? 2 : 0,
    shadowColor: AppTheme.forestGreen.withValues(alpha: 0.1),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.grassGreen : Colors.black.withValues(alpha: 0.06),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.grassGreen.withValues(alpha: 0.15)
                    : AppTheme.mutedGreyGreen.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: isSelected ? AppTheme.forestGreen : AppTheme.mutedGreyGreen, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      color: AppTheme.mutedGreyGreen,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppTheme.grassGreen, size: 22),
          ],
        ),
      ),
    ),
  );
}
