import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/trek_plan_model.dart';
import '../models/trek_route_model.dart';
import '../providers/auth_provider.dart';
import '../providers/trek_provider.dart';
import '../services/offline_store_service.dart';
import '../theme/app_theme.dart';
import '../widgets/change_password_dialog.dart';
import '../widgets/create_trek_plan_sheet.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/switch_role_dialog.dart';
import '../widgets/trek_bottom_nav_bar.dart';
import '../widgets/trek_hero_header.dart';
import '../widgets/trek_qr_pass_sheet.dart';

/// Role-based Home Screen for Trekker with offline route cache,
/// trek plan registration, and offline-verifiable QR Trek Pass display.
class TrekkerHomeScreen extends StatefulWidget {
  const TrekkerHomeScreen({super.key});

  @override
  State<TrekkerHomeScreen> createState() => _TrekkerHomeScreenState();
}

class _TrekkerHomeScreenState extends State<TrekkerHomeScreen> {
  int _navIndex = 0;
  TrekProvider? _fallbackTrekProvider;
  bool _initialized = false;

  TrekProvider _resolveTrekProvider(BuildContext context, {bool listen = true}) {
    try {
      return Provider.of<TrekProvider>(context, listen: listen);
    } catch (_) {
      return _fallbackTrekProvider ??= TrekProvider(
        offlineStore: OfflineStoreService(inMemoryOnly: true),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final trek = _resolveTrekProvider(context, listen: false);
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await trek.loadOfflineCache(userId: auth.userId);
        if (auth.token != null && auth.token!.isNotEmpty) {
          await Future.wait([
            trek.fetchRoutes(token: auth.token),
            trek.fetchMyTrekPlans(token: auth.token, userId: auth.userId),
          ]);
        }
      });
    }
  }

  @override
  void dispose() {
    _fallbackTrekProvider?.dispose();
    super.dispose();
  }

  Future<void> _openCreatePlan(AuthProvider auth, TrekProvider trek) async {
    if (trek.routes.isEmpty && auth.token != null) {
      await trek.fetchRoutes(token: auth.token);
    }
    if (!mounted) return;
    final created = await showCreateTrekPlanSheet(
      context,
      routes: trek.routes,
      trekProvider: trek,
      token: auth.token,
      userId: auth.userId,
    );
    if (created != null && mounted) {
      setState(() => _navIndex = 2);
      await showTrekQrPassSheet(
        context,
        plan: created,
        onCancelPlan: () => trek.cancelTrekPlan(
          token: auth.token,
          userId: auth.userId,
          trekId: created.trekId,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final trekProvider = _resolveTrekProvider(context);
    final userName = authProvider.name ?? 'Trekker';

    return AnimatedBuilder(
      animation: trekProvider,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.warmCream,
          appBar: AppBar(
            backgroundColor: AppTheme.warmCream,
            elevation: 0,
            title: Text(
              'Trekker Portal',
              style: GoogleFonts.nunito(
                color: AppTheme.forestGreen,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: AppTheme.forestGreen),
                tooltip: 'Sync Plans & Routes',
                onPressed: () async {
                  await trekProvider.fetchRoutes(token: authProvider.token);
                  await trekProvider.fetchMyTrekPlans(
                    token: authProvider.token,
                    userId: authProvider.userId,
                  );
                },
              ),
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
            onTap: (index) => setState(() => _navIndex = index),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.terrain_outlined),
                activeIcon: Icon(Icons.terrain),
                label: 'Explore',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.map_outlined),
                activeIcon: Icon(Icons.map),
                label: 'Routes',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.qr_code_2_outlined),
                activeIcon: Icon(Icons.qr_code_2),
                label: 'Check-in',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
          body: _buildTabBody(authProvider, trekProvider, userName),
        );
      },
    );
  }

  Widget _buildTabBody(AuthProvider auth, TrekProvider trek, String userName) {
    switch (_navIndex) {
      case 1:
        return _buildRoutesTab(auth, trek);
      case 2:
        return _buildMyPlansTab(auth, trek);
      case 3:
        return _buildProfileTab(auth, trek, userName);
      case 0:
      default:
        return _buildExploreTab(auth, trek, userName);
    }
  }

  Widget _buildExploreTab(AuthProvider auth, TrekProvider trek, String userName) {
    final activePlan = trek.myPlans.where((p) => p.isActive).firstOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrekHeroHeader(
            title: 'Namaste, $userName',
            subtitle: 'Your offline trekking companion. Explore trails and carry signed QR check-in passes.',
            badgeText: 'Trekker',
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
                  const Icon(Icons.offline_pin_rounded, size: 16, color: AppTheme.forestGreen),
                  const SizedBox(width: 6),
                  Text(
                    trek.isOfflineFallback
                        ? 'Offline Mode (${trek.myPlans.length} cached passes)'
                        : 'Offline Pass Ready (${trek.myPlans.length} plans cached)',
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
                if (activePlan != null) ...[
                  Text(
                    'Active Trek Pass',
                    style: GoogleFonts.nunito(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkCharcoal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildActivePlanHighlight(auth, trek, activePlan),
                  const SizedBox(height: 18),
                ],

                Text(
                  'Trekker Features',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkCharcoal,
                  ),
                ),
                const SizedBox(height: 14),

                _buildFeatureCard(
                  icon: Icons.add_location_alt_outlined,
                  title: 'Create Trek Plan',
                  subtitle: 'Plan your route, emergency contacts and dates',
                  badgeLabel: 'Ready',
                  onTap: () => _openCreatePlan(auth, trek),
                ),
                const SizedBox(height: 12),

                _buildFeatureCard(
                  icon: Icons.qr_code_2_outlined,
                  title: 'My Plans and Trek Code',
                  subtitle: 'Access your active QR trek passes for offline checkpoint verification',
                  badgeLabel: '${trek.myPlans.length} saved',
                  onTap: () => setState(() => _navIndex = 2),
                ),
                const SizedBox(height: 12),

                _buildFeatureCard(
                  icon: Icons.map_outlined,
                  title: 'Browse Trail Checkpoints',
                  subtitle: 'Explore elevation waypoints across Nepal trekking corridors',
                  badgeLabel: '${trek.routes.length} routes',
                  onTap: () => setState(() => _navIndex = 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivePlanHighlight(AuthProvider auth, TrekProvider trek, TrekPlan plan) {
    return InkWell(
      onTap: () => showTrekQrPassSheet(
        context,
        plan: plan,
        onCancelPlan: () => trek.cancelTrekPlan(
          token: auth.token,
          userId: auth.userId,
          trekId: plan.trekId,
        ),
      ),
      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.forestGreen, Color(0xFF3E614D)],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusCard),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 32),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.routeName,
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${plan.trekCode} • ${plan.startDate} → ${plan.expectedEndDate}',
                    style: GoogleFonts.nunito(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _buildRoutesTab(AuthProvider auth, TrekProvider trek) {
    return RefreshIndicator(
      onRefresh: () => trek.fetchRoutes(token: auth.token),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nepal Trekking Routes',
                style: GoogleFonts.nunito(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkCharcoal,
                ),
              ),
              if (trek.isLoadingRoutes)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Cached on your device for offline trail reference.',
            style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedGreyGreen),
          ),
          const SizedBox(height: 14),
          if (trek.routes.isEmpty)
            _buildEmptyStateCard(
              icon: Icons.map_outlined,
              title: 'No Routes Cached Yet',
              subtitle: 'Connect to the backend server to download trail corridors.',
              actionLabel: 'Reload Routes',
              onAction: () => trek.fetchRoutes(token: auth.token),
            )
          else
            ...trek.routes.map((route) => _buildRouteCard(route, auth, trek)),
        ],
      ),
    );
  }

  Widget _buildRouteCard(TrekRoute route, AuthProvider auth, TrekProvider trek) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        boxShadow: AppTheme.softShadow,
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        shape: const Border(),
        leading: CircleAvatar(
          backgroundColor: AppTheme.grassGreen.withValues(alpha: 0.14),
          child: const Icon(Icons.terrain, color: AppTheme.forestGreen),
        ),
        title: Text(
          route.routeName,
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkCharcoal,
          ),
        ),
        subtitle: Text(
          '${route.region} • ${route.difficulty} • ${route.estimatedDays} days (${route.checkpoints.length} checkpoints)',
          style: GoogleFonts.nunito(fontSize: 12.5, color: AppTheme.mutedGreyGreen),
        ),
        children: [
          ...route.checkpoints.map(
            (cp) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: AppTheme.forestGreen.withValues(alpha: 0.1),
                    child: Text(
                      '${cp.sequenceOrder}',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.forestGreen,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      cp.checkpointName,
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkCharcoal,
                      ),
                    ),
                  ),
                  Text(
                    '${cp.altitudeMeters} m',
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.forestGreen,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openCreatePlan(auth, trek),
              icon: const Icon(Icons.add_location_alt_outlined, size: 18),
              label: const Text('Plan This Trek'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyPlansTab(AuthProvider auth, TrekProvider trek) {
    return RefreshIndicator(
      onRefresh: () => trek.fetchMyTrekPlans(token: auth.token, userId: auth.userId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My Trek Plans & QR Passes',
                style: GoogleFonts.nunito(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkCharcoal,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openCreatePlan(auth, trek),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New Plan'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (trek.isLoadingPlans && trek.myPlans.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (trek.myPlans.isEmpty)
            _buildEmptyStateCard(
              icon: Icons.qr_code_2_outlined,
              title: 'No Trek Plans Yet',
              subtitle: 'Register your trek itinerary to generate an offline-verifiable QR pass.',
              actionLabel: 'Create Trek Plan',
              onAction: () => _openCreatePlan(auth, trek),
            )
          else
            ...trek.myPlans.map((plan) => _buildPlanCard(auth, trek, plan)),
        ],
      ),
    );
  }

  Widget _buildPlanCard(AuthProvider auth, TrekProvider trek, TrekPlan plan) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => showTrekQrPassSheet(
          context,
          plan: plan,
          onCancelPlan: () => trek.cancelTrekPlan(
            token: auth.token,
            userId: auth.userId,
            trekId: plan.trekId,
          ),
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            boxShadow: AppTheme.softShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.grassGreen.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.qr_code_2, color: AppTheme.forestGreen, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            plan.routeName,
                            style: GoogleFonts.nunito(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkCharcoal,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: plan.isActive
                                ? AppTheme.grassGreen.withValues(alpha: 0.16)
                                : AppTheme.mutedGreyGreen.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            plan.status,
                            style: GoogleFonts.nunito(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: plan.isActive ? AppTheme.forestGreen : AppTheme.mutedGreyGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${plan.trekCode} • ${plan.startDate} → ${plan.expectedEndDate}',
                      style: GoogleFonts.nunito(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.forestGreen,
                      ),
                    ),
                    Text(
                      '${plan.checkins.length} checkpoints logged • Tap to open QR pass',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppTheme.mutedGreyGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileTab(AuthProvider auth, TrekProvider trek, String userName) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            boxShadow: AppTheme.softShadow,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppTheme.grassGreen.withValues(alpha: 0.15),
                child: const Icon(Icons.person, color: AppTheme.forestGreen, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: GoogleFonts.nunito(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkCharcoal,
                      ),
                    ),
                    Text(
                      'Role: Trekker • ${trek.myPlans.length} cached plans',
                      style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedGreyGreen),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ListTile(
          tileColor: Colors.white.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: const Icon(Icons.lock_outline, color: AppTheme.forestGreen),
          title: const Text('Change Password'),
          onTap: () => showChangePasswordDialog(context),
        ),
        const SizedBox(height: 10),
        ListTile(
          tileColor: Colors.white.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: const Icon(Icons.swap_horiz, color: AppTheme.forestGreen),
          title: const Text('Switch Role (Demo)'),
          onTap: () => showSwitchRoleDialog(context),
        ),
        const SizedBox(height: 20),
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyStateCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppTheme.forestGreen),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.nunito(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkCharcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedGreyGreen),
          ),
          const SizedBox(height: 14),
          ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String badgeLabel,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      child: Container(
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
                          badgeLabel,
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
            const Icon(Icons.chevron_right, color: AppTheme.mutedGreyGreen),
          ],
        ),
      ),
    );
  }
}
