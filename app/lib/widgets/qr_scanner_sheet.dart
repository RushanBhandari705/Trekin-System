import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme/app_theme.dart';

/// Opens a QR camera scanner with a manual/paste fallback for emulator testing
/// or damaged/dead trekker phones. Returns the scanned/entered raw string.
Future<String?> showQrScannerSheet(BuildContext context) async {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => const _QrScannerSheet(),
  );
}

class _QrScannerSheet extends StatefulWidget {
  const _QrScannerSheet();

  @override
  State<_QrScannerSheet> createState() => _QrScannerSheetState();
}

class _QrScannerSheetState extends State<_QrScannerSheet> {
  final MobileScannerController _scannerController = MobileScannerController();
  final TextEditingController _manualCtrl = TextEditingController();
  bool _hasPopped = false;

  @override
  void dispose() {
    _scannerController.dispose();
    _manualCtrl.dispose();
    super.dispose();
  }

  void _submitRaw(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || _hasPopped) return;
    _hasPopped = true;
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: AppTheme.warmCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.mutedGreyGreen.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Scan Trekker QR Pass',
                  style: GoogleFonts.nunito(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkCharcoal,
                  ),
                ),
                IconButton(
                  tooltip: 'Toggle Flashlight',
                  icon: const Icon(Icons.flashlight_on_outlined, color: AppTheme.forestGreen),
                  onPressed: () => _scannerController.toggleTorch(),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Live Camera Scanner
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 230,
                width: double.infinity,
                child: MobileScanner(
                  controller: _scannerController,
                  onDetect: (capture) {
                    for (final barcode in capture.barcodes) {
                      final raw = barcode.rawValue;
                      if (raw != null && raw.isNotEmpty) {
                        _submitRaw(raw);
                        break;
                      }
                    }
                  },
                  errorBuilder: (context, error) {
                    return Container(
                      color: AppTheme.darkCharcoal,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Camera unavailable on this device/emulator.\nPaste the QR payload or enter the Trek Code below.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Manual Fallback (Paste QR Payload or Trek Code)',
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.forestGreen,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _manualCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Paste {"v":1,"tid":...} or type TRK-XXXXXX',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () => _submitRaw(_manualCtrl.text),
                icon: const Icon(Icons.verified_outlined),
                label: const Text('Verify & Load Trekker'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
