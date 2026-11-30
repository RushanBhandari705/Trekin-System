import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/change_password_dialog.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/switch_role_dialog.dart';
import '../widgets/trek_bottom_nav_bar.dart';
import '../widgets/trek_hero_header.dart';

/// Role-based Home Screen for System Administrator
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final userName = authProvider.name ?? 'Admin';

    return Scaffold(
      backgroundColor: AppTheme.warmCream,
      appBar: AppBar(
        backgroundColor: AppTheme.warmCream,
        elevation: 0,
        title: Text(
          'Admin Portal',
          style: GoogleFonts.nunito(
            color: AppTheme.forestGreen,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz, color: AppTheme.forestGreen),
            tooltip: 'Switch Role',
            onPressed: () => showSwitchRoleDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.lock_outline, color: AppTheme.forestGreen),
            tooltip: 'Change Password',
            onPressed: () => showChangePasswordDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: AppTheme.forestGreen),
            tooltip: 'Log Out',
            onPressed: () => showLogoutConfirmationDialog(context),
          ),
        ],
      ),
      bottomNavigationBar: TrekBottomNavBar(
        currentIndex: _navIndex,
        onTap: (index) {
          setState(() {
            _navIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Users',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.alt_route_outlined),
            activeIcon: Icon(Icons.alt_route),
            label: 'Routes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics_outlined),
            activeIcon: Icon(Icons.analytics),
            label: 'Reports',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Header with misty mountain photo and cream fog fade
            TrekHeroHeader(
              title: userName.startsWith('Admin') ? userName : 'Admin $userName',
              subtitle: 'System administration and national trekking route management.',
              badgeText: 'Admin',
              statusWidget: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.grassGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.grassGreen.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.security_rounded, size: 16, color: AppTheme.forestGreen),
                    const SizedBox(width: 6),
                    Text(
                      'Security Clearance: Level 3 (Full Access)',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppTheme.forestGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Management Modules',
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 14),

                  _buildFeatureCard(
                    icon: Icons.people_alt_outlined,
                    title: 'Users',
                    subtitle: 'Manage checkpoint officers, trekkers, and system accounts',
                  ),
                  const SizedBox(height: 12),

                  _buildFeatureCard(
                    icon: Icons.alt_route_outlined,
                    title: 'Routes & Checkpoints',
                    subtitle: 'Configure trekking corridors, stations, and elevation waypoints',
                  ),
                  const SizedBox(height: 12),

                  _buildFeatureCard(
                    icon: Icons.alarm_outlined,
                    title: 'Overdue Treks',
                    subtitle: 'Monitor missing check-ins, delayed trekkers, and alert teams',
                  ),
                  const SizedBox(height: 12),

                  _buildFeatureCard(
                    icon: Icons.analytics_outlined,
                    title: 'Reports & Audits',
                    subtitle: 'Generate trekking traffic statistics and checkpoint audit trails',
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () => showLogoutConfirmationDialog(context),
                      icon: const Icon(Icons.logout, color: AppTheme.errorRed, size: 20),
                      label: Text(
                        'Log Out',
                        style: GoogleFonts.nunito(
                          color: AppTheme.errorRed,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppTheme.errorRed, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.0),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.grassGreen.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppTheme.forestGreen, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: GoogleFonts.nunito(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkCharcoal,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.grassGreen.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'coming soon',
                        style: GoogleFonts.nunito(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.forestGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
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
        ],
      ),
    );
  }
}
