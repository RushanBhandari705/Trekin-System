import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/offline_checkin_model.dart';
import '../providers/auth_provider.dart';
import '../providers/trek_provider.dart';
import '../services/offline_store_service.dart';
import '../services/qr_signature_service.dart';
import '../theme/app_theme.dart';
import '../widgets/change_password_dialog.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/qr_scanner_sheet.dart';
import '../widgets/switch_role_dialog.dart';
import '../widgets/trek_bottom_nav_bar.dart';
import '../widgets/trek_hero_header.dart';

/// Role-based Home Screen for Checkpoint Officer with offline QR verification,
/// station selection, local check-in queue, and batch sync.
class OfficerHomeScreen extends StatefulWidget {
  const OfficerHomeScreen({super.key});

  @override
  State<OfficerHomeScreen> createState() => _OfficerHomeScreenState();
}

class _OfficerHomeScreenState extends State<OfficerHomeScreen> {
  int _navIndex = 0;
  TrekProvider? _fallbackTrekProvider;
  bool _initialized = false;

  // Pending scanned/entered trekker preview before officer taps Record Check-in
  QrVerificationResult? _scannedQr;
  String? _manualTrekCode;
  String? _manualTrekkerName;
  int? _manualTrekId;
  int? _manualRouteId;
  String? _manualRouteName;
  final TextEditingController _remarksCtrl = TextEditingController();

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
        await trek.loadOfflineCache();
        if (auth.token != null && auth.token!.isNotEmpty) {
          await trek.bootstrapOfficer(token: auth.token);
        }
      });
    }
  }

  @override
  void dispose() {
    _remarksCtrl.dispose();
    _fallbackTrekProvider?.dispose();
    super.dispose();
  }

  void _clearPendingScan() {
    setState(() {
      _scannedQr = null;
      _manualTrekCode = null;
      _manualTrekkerName = null;
      _manualTrekId = null;
      _manualRouteId = null;
      _manualRouteName = null;
      _remarksCtrl.clear();
    });
  }

  Future<void> _handleScanOrEntry(AuthProvider auth, TrekProvider trek) async {
    if (trek.selectedCheckpoint == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your checkpoint station first.')),
      );
      return;
    }

    final raw = await showQrScannerSheet(context);
    if (raw == null || !mounted) return;

    final trimmed = raw.trim();
    if (trimmed.startsWith('{')) {
      final result = trek.verifyQrOffline(trimmed);
      setState(() {
        _scannedQr = result;
        _manualTrekCode = null;
        _manualTrekkerName = null;
        _manualTrekId = null;
        _manualRouteId = null;
        _manualRouteName = null;
      });
    } else {
      // Manual Trek Code entry (tries online lookup first, falls back to offline manual queue)
      final code = trimmed.toUpperCase();
      final onlinePlan = await trek.lookupTrekOnline(token: auth.token, trekCode: code);
      if (!mounted) return;
      setState(() {
        _scannedQr = null;
        _manualTrekCode = code;
        _manualTrekId = onlinePlan?.trekId;
        _manualTrekkerName = onlinePlan?.trekkerName ?? 'Offline Manual Entry';
        _manualRouteId = onlinePlan?.routeId;
        _manualRouteName = onlinePlan?.routeName ?? (trek.selectedCheckpointRoute?.routeName ?? '');
      });
    }
  }

  Future<void> _recordCheckin(AuthProvider auth, TrekProvider trek) async {
    final checkpoint = trek.selectedCheckpoint;
    final route = trek.selectedCheckpointRoute;
    if (checkpoint == null || route == null) return;

    if (_scannedQr != null) {
      final qr = _scannedQr!;
      if (qr.status == QrVerificationStatus.tampered ||
          qr.status == QrVerificationStatus.invalidFormat) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.errorRed,
            content: Text('Cannot check in: QR payload failed verification.'),
          ),
        );
        return;
      }
      if (qr.routeId != null && qr.routeId != checkpoint.routeId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.errorRed,
            content: Text(
              'Route mismatch! Trekker is registered for ${qr.routeName}, not ${route.routeName}.',
            ),
          ),
        );
        return;
      }

      await trek.recordOfflineCheckin(
        trekId: qr.trekId,
        trekCode: qr.trekCode ?? '',
        trekkerName: qr.trekkerName ?? 'Trekker',
        routeId: qr.routeId,
        routeName: qr.routeName ?? route.routeName,
        checkpoint: checkpoint,
        officerId: auth.userId ?? 0,
        remarks: _remarksCtrl.text,
        signatureVerifiedOffline: qr.isValid,
      );
    } else if (_manualTrekCode != null) {
      if (_manualRouteId != null && _manualRouteId != checkpoint.routeId) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.errorRed,
            content: Text(
              'Route mismatch! Trekker is registered for $_manualRouteName, not ${route.routeName}.',
            ),
          ),
        );
        return;
      }

      await trek.recordOfflineCheckin(
        trekId: _manualTrekId,
        trekCode: _manualTrekCode!,
        trekkerName: _manualTrekkerName ?? 'Offline Manual Entry',
        routeId: _manualRouteId ?? checkpoint.routeId,
        routeName: _manualRouteName ?? route.routeName,
        checkpoint: checkpoint,
        officerId: auth.userId ?? 0,
        remarks: _remarksCtrl.text,
        signatureVerifiedOffline: false,
      );
    }

    _clearPendingScan();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Check-in saved locally at ${checkpoint.checkpointName}. Ready to sync.'),
        ),
      );
    }
  }

  Future<void> _pickCheckpointStation(TrekProvider trek) async {
    if (trek.routes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No routes cached. Tap Sync / Bootstrap while online.')),
      );
      return;
    }

    await showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.warmCream,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, scrollCtrl) {
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Text(
                  'Select Active Checkpoint Station',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkCharcoal,
                  ),
                ),
                const SizedBox(height: 12),
                ...trek.routes.map(
                  (route) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          route.routeName,
                          style: GoogleFonts.nunito(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.forestGreen,
                          ),
                        ),
                      ),
                      ...route.checkpoints.map(
                        (cp) => ListTile(
                          tileColor: Colors.white.withValues(alpha: 0.9),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          leading: CircleAvatar(
                            radius: 14,
                            backgroundColor: AppTheme.grassGreen.withValues(alpha: 0.16),
                            child: Text(
                              '${cp.sequenceOrder}',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.forestGreen,
                              ),
                            ),
                          ),
                          title: Text(cp.checkpointName),
                          subtitle: Text('${cp.altitudeMeters} m'),
                          trailing: trek.selectedCheckpointId == cp.checkpointId
                              ? const Icon(Icons.check_circle, color: AppTheme.grassGreen)
                              : null,
                          onTap: () {
                            trek.selectCheckpoint(cp.checkpointId);
                            Navigator.of(sheetCtx).pop();
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final trekProvider = _resolveTrekProvider(context);
    final userName = authProvider.name ?? 'Officer';

    return AnimatedBuilder(
      animation: trekProvider,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: AppTheme.warmCream,
          appBar: AppBar(
            backgroundColor: AppTheme.warmCream,
            elevation: 0,
            title: Text(
              'Officer Portal',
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
            onTap: (index) => setState(() => _navIndex = index),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.qr_code_scanner_outlined),
                activeIcon: Icon(Icons.qr_code_scanner),
                label: 'Check-in',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.sync_outlined),
                activeIcon: Icon(Icons.sync),
                label: 'Sync',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long_outlined),
                activeIcon: Icon(Icons.receipt_long),
                label: 'Logs',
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
        return _buildSyncTab(auth, trek);
      case 2:
        return _buildLogsTab(trek);
      case 3:
        return _buildProfileTab(auth, trek, userName);
      case 0:
      default:
        return _buildCheckinTab(auth, trek, userName);
    }
  }

  Widget _buildCheckinTab(AuthProvider auth, TrekProvider trek, String userName) {
    final station = trek.selectedCheckpoint;
    final stationRoute = trek.selectedCheckpointRoute;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrekHeroHeader(
            title: userName.startsWith('Officer') ? userName : 'Officer $userName',
            subtitle: 'Field checkpoint operations and offline QR trekker verification.',
            badgeText: 'Officer',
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
                  Icon(
                    trek.hasQrVerificationKey ? Icons.verified_user : Icons.wifi_off_rounded,
                    size: 16,
                    color: AppTheme.forestGreen,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    trek.hasQrVerificationKey
                        ? 'Offline QR Key Ready (${trek.unsyncedCount} queued)'
                        : 'Offline Check-in Ready (${trek.unsyncedCount} queued)',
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
                // Active Station Card
                InkWell(
                  onTap: () => _pickCheckpointStation(trek),
                  borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.forestGreen,
                      borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: Colors.white, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                station != null
                                    ? '${station.checkpointName} (${station.altitudeMeters}m)'
                                    : 'Select Active Checkpoint',
                                style: GoogleFonts.nunito(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                stationRoute != null
                                    ? '${stationRoute.routeName} • Stop #${station!.sequenceOrder}'
                                    : 'Tap to choose your route & checkpoint station',
                                style: GoogleFonts.nunito(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.edit_location_alt_outlined, color: Colors.white),
                      ],
                    ),
                  ),
                ),

                if (_scannedQr != null || _manualTrekCode != null) ...[
                  const SizedBox(height: 16),
                  _buildScannedPreviewCard(auth, trek),
                ],

                const SizedBox(height: 18),
                Text(
                  'Officer Operations',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkCharcoal,
                  ),
                ),
                const SizedBox(height: 14),

                _buildFeatureCard(
                  icon: Icons.qr_code_scanner_rounded,
                  title: 'Scan QR & Check In',
                  subtitle: 'Verify signed trekker QR passes or enter Trek Code offline',
                  badgeLabel: 'Offline Ready',
                  onTap: () => _handleScanOrEntry(auth, trek),
                ),
                const SizedBox(height: 12),

                _buildFeatureCard(
                  icon: Icons.sync_rounded,
                  title: 'Sync',
                  subtitle: 'Transmit ${trek.unsyncedCount} cached records when network returns',
                  badgeLabel: '${trek.unsyncedCount} pending',
                  onTap: () => setState(() => _navIndex = 1),
                ),
                const SizedBox(height: 12),

                _buildFeatureCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'Checkpoint Log',
                  subtitle: 'Review ${trek.localCheckins.length} check-in entries logged on device',
                  badgeLabel: 'View Logs',
                  onTap: () => setState(() => _navIndex = 2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannedPreviewCard(AuthProvider auth, TrekProvider trek) {
    final qr = _scannedQr;
    final bool isTampered =
        qr != null && (qr.status == QrVerificationStatus.tampered || qr.status == QrVerificationStatus.invalidFormat);
    final bool isVerified = qr != null && qr.isValid;

    final Color bannerColor = isTampered
        ? AppTheme.errorRed
        : (isVerified ? AppTheme.grassGreen : AppTheme.warningAmber);

    final String bannerText = isTampered
        ? (qr.errorMessage ?? 'Invalid / Tampered QR Signature')
        : (isVerified
            ? 'Signature Verified Offline'
            : (qr?.errorMessage ?? 'Manual Trek Code (Will verify during server sync)'));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: bannerColor.withValues(alpha: 0.6), width: 1.4),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: bannerColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isTampered
                      ? Icons.gpp_bad_outlined
                      : (isVerified ? Icons.verified_rounded : Icons.info_outline),
                  color: bannerColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    bannerText,
                    style: GoogleFonts.nunito(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: isTampered ? AppTheme.errorRed : AppTheme.darkCharcoal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            qr?.trekkerName ?? _manualTrekkerName ?? 'Trekker',
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkCharcoal,
            ),
          ),
          Text(
            'Code: ${qr?.trekCode ?? _manualTrekCode} • ${qr?.routeName ?? _manualRouteName ?? ''}',
            style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.forestGreen, fontWeight: FontWeight.w700),
          ),
          if (qr?.emergencyContactName != null && qr!.emergencyContactName!.isNotEmpty)
            Text(
              'ICE: ${qr.emergencyContactName} (${qr.emergencyContactPhone})',
              style: GoogleFonts.nunito(fontSize: 12.5, color: AppTheme.mutedGreyGreen),
            ),
          if (!isTampered) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _remarksCtrl,
              decoration: const InputDecoration(
                labelText: 'Remarks (optional)',
                hintText: 'e.g. Healthy, acclimatizing normally',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _clearPendingScan,
                    child: const Text('Discard'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () => _recordCheckin(auth, trek),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text('Record Check-in'),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _clearPendingScan, child: const Text('Dismiss')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSyncTab(AuthProvider auth, TrekProvider trek) {
    final pending = trek.pendingCheckins;
    final lastSummary = trek.lastSyncSummary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.grassGreen.withValues(alpha: 0.16),
                    child: const Icon(Icons.cloud_upload_outlined, color: AppTheme.forestGreen),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${pending.length} Pending Check-ins',
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkCharcoal,
                          ),
                        ),
                        Text(
                          'Stored safely on device until uploaded.',
                          style: GoogleFonts.nunito(fontSize: 12.5, color: AppTheme.mutedGreyGreen),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: trek.isSyncing || pending.isEmpty
                      ? null
                      : () async {
                          final res = await trek.syncPendingCheckins(token: auth.token);
                          if (!mounted) return;
                          if (res != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Synced ${res.synced}, Duplicates ${res.duplicates}, Rejected ${res.rejected}',
                                ),
                              ),
                            );
                          } else if (trek.errorMessage != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.warningAmber,
                                content: Text(trek.errorMessage!),
                              ),
                            );
                          }
                        },
                  icon: trek.isSyncing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.sync_rounded),
                  label: Text(trek.isSyncing ? 'Syncing Batch...' : 'Sync Pending Check-ins'),
                ),
              ),
              if (lastSummary != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Last Sync: ${lastSummary.synced} synced, ${lastSummary.duplicates} deduplicated, ${lastSummary.rejected} rejected',
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.forestGreen,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Pending / Retry Queue',
          style: GoogleFonts.nunito(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkCharcoal,
          ),
        ),
        const SizedBox(height: 10),
        if (pending.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'All offline records are synced with the server.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 13.5, color: AppTheme.mutedGreyGreen),
            ),
          )
        else
          ...pending.map(_buildCheckinLogTile),
      ],
    );
  }

  Widget _buildLogsTab(TrekProvider trek) {
    final logs = trek.localCheckins;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        Text(
          'Checkpoint Activity Logs (${logs.length})',
          style: GoogleFonts.nunito(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppTheme.darkCharcoal,
          ),
        ),
        const SizedBox(height: 12),
        if (logs.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'No check-ins recorded yet. Scan a Trekker QR code from the Check-in tab.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(fontSize: 13.5, color: AppTheme.mutedGreyGreen),
            ),
          )
        else
          ...logs.map(_buildCheckinLogTile),
      ],
    );
  }

  Widget _buildCheckinLogTile(OfflineCheckin item) {
    final isSynced = item.syncStatus == CheckinSyncStatus.synced;
    final isFailed = item.syncStatus == CheckinSyncStatus.failed;
    final Color badgeColor =
        isSynced ? AppTheme.grassGreen : (isFailed ? AppTheme.errorRed : AppTheme.warningAmber);
    final String badgeText = isSynced ? 'Synced' : (isFailed ? 'Failed' : 'Pending');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.trekkerName} (${item.trekCode})',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkCharcoal,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badgeText,
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isSynced ? AppTheme.forestGreen : badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${item.checkpointName} (${item.altitudeMeters}m) • ${item.routeName}',
            style: GoogleFonts.nunito(fontSize: 12.5, color: AppTheme.mutedGreyGreen),
          ),
          if (item.remarks != null && item.remarks!.isNotEmpty)
            Text(
              'Note: ${item.remarks}',
              style: GoogleFonts.nunito(fontSize: 12.5, color: AppTheme.darkCharcoal),
            ),
          if (item.syncError != null && item.syncError!.isNotEmpty)
            Text(
              'Error: ${item.syncError}',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AppTheme.errorRed,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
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
                child: const Icon(Icons.shield_outlined, color: AppTheme.forestGreen, size: 28),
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
                      'Officer • ${trek.hasQrVerificationKey ? 'Offline QR Key Cached' : 'Bootstrap Needed'}',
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
          leading: const Icon(Icons.download_for_offline_outlined, color: AppTheme.forestGreen),
          title: const Text('Refresh Offline Bootstrap'),
          subtitle: const Text('Update routes, checkpoints & QR verification key'),
          onTap: () async {
            await trek.bootstrapOfficer(token: auth.token);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    trek.hasQrVerificationKey
                        ? 'Offline routes & QR verification key refreshed.'
                        : 'Could not reach server. Using cached data.',
                  ),
                ),
              );
            }
          },
        ),
        const SizedBox(height: 10),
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
