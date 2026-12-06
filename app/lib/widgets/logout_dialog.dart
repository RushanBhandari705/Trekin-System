import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/trek_provider.dart';
import '../theme/app_theme.dart';

/// Display logout confirmation dialog checking for pending unsynced records
Future<void> showLogoutConfirmationDialog(BuildContext context) async {
  final authProvider = Provider.of<AuthProvider>(context, listen: false);

  // Check pending offline check-in count before terminating session
  int unsyncedCount = authProvider.getUnsyncedCheckinCount();
  try {
    unsyncedCount = Provider.of<TrekProvider>(context, listen: false).unsyncedCount;
  } catch (_) {
    // Fallback if TrekProvider is not mounted above this context (e.g. isolated unit tests)
  }

  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        backgroundColor: AppTheme.warmCream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.errorRed.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout, color: AppTheme.errorRed, size: 20),
            ),
            const SizedBox(width: 12),
            Text(
              'Confirm Logout',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: AppTheme.darkCharcoal,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to log out of TrekTrail?',
              style: GoogleFonts.nunito(fontSize: 14.5, color: AppTheme.darkCharcoal),
            ),
            if (unsyncedCount > 0) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warningAmber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.warningAmber.withValues(alpha: 0.4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppTheme.warningAmber, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You have $unsyncedCount unsynced check-in records. They will remain safely stored on this phone and upload automatically on your next login and sync.',
                        style: GoogleFonts.nunito(
                          fontSize: 12.5,
                          color: AppTheme.darkCharcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.nunito(color: AppTheme.mutedGreyGreen, fontWeight: FontWeight.w700),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Log Out', style: GoogleFonts.nunito(fontWeight: FontWeight.w800)),
          ),
        ],
      );
    },
  );

  if (confirmed == true && context.mounted) {
    await authProvider.logout();
  }
}
