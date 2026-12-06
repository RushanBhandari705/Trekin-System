import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/trek_plan_model.dart';
import '../theme/app_theme.dart';

/// Displays a Trekker's offline-verifiable QR Trek Pass and checkpoint progress.
Future<void> showTrekQrPassSheet(
  BuildContext context, {
  required TrekPlan plan,
  VoidCallback? onCancelPlan,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.94,
        builder: (_, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppTheme.warmCream,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.mutedGreyGreen.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Offline Trek Pass',
                            style: GoogleFonts.nunito(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkCharcoal,
                            ),
                          ),
                          Text(
                            plan.routeName,
                            style: GoogleFonts.nunito(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.mutedGreyGreen,
                            ),
                          ),
                        ],
                      ),
                      _StatusChip(status: plan.status),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // QR Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      children: [
                        if (plan.qrPayload.isNotEmpty)
                          QrImageView(
                            data: plan.qrPayload,
                            version: QrVersions.auto,
                            size: 210,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: AppTheme.forestGreen,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: AppTheme.darkCharcoal,
                            ),
                          )
                        else
                          const Icon(Icons.qr_code_2, size: 160, color: AppTheme.mutedGreyGreen),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.grassGreen.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            plan.trekCode,
                            style: GoogleFonts.nunito(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                              color: AppTheme.forestGreen,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Show this QR code to any checkpoint officer — works 100% offline.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.nunito(
                            fontSize: 12.5,
                            color: AppTheme.mutedGreyGreen,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: plan.qrPayload));
                            if (sheetContext.mounted) {
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                const SnackBar(
                                  content: Text('Signed QR payload copied to clipboard'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text('Copy Signed QR Payload'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Plan metadata card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: Column(
                      children: [
                        _DetailRow(label: 'Trekker', value: plan.trekkerName),
                        _DetailRow(
                          label: 'Dates',
                          value: '${plan.startDate}  →  ${plan.expectedEndDate}',
                        ),
                        _DetailRow(
                          label: 'Emergency Contact',
                          value: '${plan.emergencyContactName} (${plan.emergencyContactPhone})',
                        ),
                      ],
                    ),
                  ),

                  if (plan.checkins.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Checkpoint Progress (${plan.checkins.length})',
                        style: GoogleFonts.nunito(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkCharcoal,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...plan.checkins.map(
                      (ci) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle, color: AppTheme.grassGreen, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${ci.checkpointName} (${ci.altitudeMeters}m)',
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppTheme.darkCharcoal,
                                    ),
                                  ),
                                  if (ci.remarks != null && ci.remarks!.isNotEmpty)
                                    Text(
                                      ci.remarks!,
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
                  ],

                  if (plan.isActive && onCancelPlan != null) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          onCancelPlan();
                        },
                        icon: const Icon(Icons.cancel_outlined, color: AppTheme.errorRed),
                        label: Text(
                          'Cancel Trek Plan',
                          style: GoogleFonts.nunito(
                            color: AppTheme.errorRed,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppTheme.errorRed),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final isActive = status == 'active';
    final color = isActive ? AppTheme.grassGreen : AppTheme.mutedGreyGreen;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        status.toUpperCase(),
        style: GoogleFonts.nunito(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: isActive ? AppTheme.forestGreen : AppTheme.mutedGreyGreen,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.mutedGreyGreen,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkCharcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
